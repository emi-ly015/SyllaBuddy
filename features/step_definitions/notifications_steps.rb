Given('I am a signed-in user') do
  travel_to(Time.zone.local(2026, 11, 29, 9, 0))
  ActionMailer::Base.deliveries.clear
  @user = User.create!(email: "el4100@nyu.edu", password: "password123")

  visit new_user_session_path
  fill_in "Email", with: @user.email
  fill_in "Password", with: "password123"
  click_button "Log in"
end

Given('I have an event {string} scheduled for {string} at {string} in {string}') do |event_name, date, time, location|
  # It might make more sense to define notifications_enabled as a boolean rather than a string in our table.
  @event = Event.create!(user_id: @user.id, event_name: event_name, event_time: Time.zone.parse("#{date} #{time}"),
    location: location, notifications_enabled: false)
end

Given('I am on the notifications settings page') do
  visit notifications_settings_path
end

Given('I have email notifications for events enabled') do
  @event.update!(notifications_enabled: true)
end

Then('an email notification should be sent to my registered email address') do
  # To test an interaction with an external email service, Rails provides Action Mailer.
  # This can inspect generated emails by the application.
  @email = ActionMailer::Base.deliveries.reverse.find do |email|
    email.to.include?(@user.email)
  end
  expect(@email).not_to be_nil
end

Then('the email should contain {string}') do |string|
  expect(@email.body.decoded).to include(string)
end

Given('I have an event {string} scheduled for {string} at {string}') do |string, string2, string3|
  @event = Event.create!(user_id: @user.id, event_name: string,
  event_time: Time.zone.parse("#{string2} #{string3}"), notifications_enabled: false)
end

Given('I have email notifications for events disabled') do
  @event.update!(notifications_enabled: false)
end

When('the current date and time reaches {string} at {string}') do |date, time|
  notification_time = Time.zone.parse("#{date} #{time}")
  expect(@event.event_time - notification_time).to eq(24.hours)
  travel_to(notification_time) do
    perform_enqueued_jobs(at: Time.current)
  end
end

Then('an email notification should not be sent to my registered email address') do
  expect(ActionMailer::Base.deliveries.any? do |email|
      email.to.include?(@user.email)
    end
  ).to be false
end

Given('the event is canceled by the organizers') do
  # This could be a new attribute to the Event table.
  @event.update!(status: "canceled")
end

Given('my subscription tier is {string}') do |tier|
  @user.update!(tier: tier.downcase)
end

When('the scheduled weekly summary time arrives for the week beginning {string}') do |string|
  # The weekly summary can be sent out every Sunday at 8:00AM
  week_start = Date.iso8601(string)
  sunday = week_start - 1.day
  summary_time = Time.zone.local(sunday.year, sunday.month, sunday.day, 8, 0)

  travel_to(summary_time) do
    WeeklySummaryJob.perform_now
  end
end

Then('I should see an error message indicating that a {string} subscription is required') do |tier|
  expect(page).to have_content("A #{tier} subscription is required")
end

Then('weekly schedule summaries should remain disabled for my account') do
  # weekly_summaries_enabled is a new attribute that would need to be added to User. This would apply for the Pro tier.
  expect(@user.reload.weekly_summaries_enabled).to be false
end

Given('I have weekly schedule summaries enabled') do
  @user.update!(weekly_summaries_enabled: true)
end

Given('I have no events, deadlines, or classes scheduled for the following week') do
  @summary_week_start = Date.new(2026, 12, 21)
  week_end = @summary_week_start + 7.days

  @user.events.where(
    event_time: @summary_week_start.beginning_of_day...week_end.beginning_of_day
  ).delete_all
end

When('the scheduled weekly summary time arrives for the following week') do
  @summary_week_start ||= Date.current.next_week(:monday)
  sunday = @summary_week_start - 1.day
  summary_time = Time.zone.local(sunday.year, sunday.month, sunday.day, 8, 0)

  travel_to(summary_time) do
    WeeklySummaryJob.perform_now
  end
end

Given('I have email notifications for private messages enabled') do
  @user.update!(message_email_notifications_enabled: true)
end

When('I receive a private message from {string}') do |string|
  @sender = User.create!(
    email: 'sender@nyu.edu',
    password: 'password123',
    first_name: string
  )

  perform_enqueued_jobs(only: PrivateMessageNotificationJob) do
    @message = PrivateMessage.create!(
      sender_id: @sender.id,
      recipient_id: @user.id,
      content: 'Hello'
    )
  end
end

Then('the email should contain a link to the message') do
  expect(@email.body.decoded).to include(private_message_path(@message))
end

When('I follow the {string} link in the email') do |string|
  expect(@email.body.decoded).to include(string)
  visit private_message_path(@message)
end

Then('I should see the message I received') do
  expect(page).to have_content(@message.content)
end

Given('I have email notifications for private messages disabled') do
  # I wrote this step while considering message_email_notifications_enabled as an attribute for the User model.
  @user.update!(message_email_notifications_enabled: false)
end

When('I receive a private message') do
  @sender = User.create!(
    email: 'test@nyu.edu',
    password: 'password123'
  )

  perform_enqueued_jobs(only: PrivateMessageNotificationJob) do
    @message = PrivateMessage.create!(
      sender_id: @sender.id,
      recipient_id: @user.id,
      content: 'Hello'
    )
  end
end

Then('the private message should remain accessible in the application') do
  expect(PrivateMessage.exists?(@message.id)).to be true
  visit private_message_path(@message)
  expect(page).to have_content(@message.content)
end

When('the sender deletes the message') do
  @message.destroy!
end

After('@notifications') do
  travel_back
  clear_enqueued_jobs
  clear_performed_jobs
end
