Before do
  @fake_google_calendar = FakeGoogleCalendarClient.new
end

Given('I have (already )connected my Google Calendar account to SyllaBuddy') do
  @calendar_connection = GoogleCalendarConnection.create!(user: @user, google_account_email: @user.email,
    access_token: "fake_access_token", refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now)
end

Given('I have a confirmed event {string} extracted from an uploaded syllabus, scheduled for {string} at {string} in {string}') do |event_name, date, time, location|
  # Reuses the create_syllabus helper from the Syllabus Upload feature.
  Course.find_or_create_by!(course_code: "CS-UY 4513") do |course|
    course.course_name = "Software Engineering"
  end
  @syllabus = create_syllabus("syllabus.pdf", "CS-UY 4513", status: "completed")

  @event = Event.create!(user: @user, syllabus: @syllabus, event_name: event_name,
    event_type: "exam", event_time: Time.zone.parse("#{date} #{time}"), location: location,
    confirmed: true)
end

When('I open the event') do
  visit event_path(@event)
end

Then('the event {string} should be added to my Google Calendar') do |event_name|
  @synced_event = @fake_google_calendar.events.find do |event|
    event[:summary] == event_name
  end
  expect(@synced_event).not_to be_nil
  expect(@event.reload.google_calendar_event_id).to eq(@synced_event[:id])
  expect(@event.google_calendar_synced?).to be true
end

Then('the synchronized event should have the date {string}, time {string}, and location {string}') do |date, time, location|
  expected_time = Time.zone.parse("#{date} #{time}")
  expect(@synced_event[:start_time]).to eq(expected_time)
  expect(@synced_event[:location]).to eq(location)
end

Given('I have not connected my Google Calendar account to SyllaBuddy') do
  expect(GoogleCalendarConnection.exists?(user: @user)).to be false
end

Then('the event should not be synchronized to Google Calendar') do
  expect(@fake_google_calendar.events).to be_empty
  expect(@event.reload.google_calendar_event_id).to be_nil
end

Given('the event has already been synchronized with Google Calendar') do
  @synced_event = @fake_google_calendar.create_event(
    summary: @event.event_name,
    start_time: @event.event_time,
    end_time: @event.end_time,
    location: @event.location
  )

  @event.update!(google_calendar_event_id: @synced_event[:id])
end

Then('no duplicate event should be created in Google Calendar') do
  matching_events = @fake_google_calendar.events.select do |event|
    event[:summary] == @event.event_name
  end
  expect(matching_events.size).to eq(1)
  expect(matching_events.first[:id]).to eq(@synced_event[:id])
  expect(@event.reload.google_calendar_event_id).to eq(@synced_event[:id])
end

When('I change the event time in Google Calendar to {string}') do |time|
  date = @event.event_time.to_date
  @pending_event_time = Time.zone.parse("#{date} #{time}")
end

When('I save the changes in Google Calendar') do
  @fake_google_calendar.update_event(@synced_event[:id], start_time: @pending_event_time)
end

When('the Google Calendar changes are synchronized with SyllaBuddy') do
  SyncGoogleCalendarChangesJob.perform_now(@calendar_connection)
end

When('I visit the SyllaBuddy timetable page') do
  visit user_timetable_path(@user, date: @event.event_time.to_date)
end

Then('I should (still )see the event {string} scheduled for {string} at {string} in {string}') do |event_name, date, time, location|
  expected_time = Time.zone.parse("#{date} #{time}")

  expect(@event.reload.event_name).to eq(event_name)
  expect(@event.event_time).to eq(expected_time)
  expect(@event.location).to eq(location)

  formatted_time = I18n.l(expected_time, format: :short)
  within('#timetable_events') do
    expect(page).to have_content("#{event_name} (#{formatted_time}) - #{location}")
  end
end

When('I do not save the changes') do
  @pending_event_time = nil
  expect(@synced_event[:start_time]).to eq(@event.event_time)
end

When('I save the event in Google Calendar without changing its details') do
  @fake_google_calendar.update_event(@synced_event[:id], {})
end

Then('no duplicate event should be created in SyllaBuddy') do
  matching_events = Event.where(user: @user, google_calendar_event_id: @synced_event[:id])
  expect(matching_events.count).to eq(1)
  expect(@event.reload.google_calendar_event_id).to eq(@synced_event[:id])
end

When('I visit the Google Calendar connection page') do
  visit new_google_calendar_connection_path
  unless GoogleCalendarConnection.exists?(user: @user)
        page.driver.options[:follow_redirects] = false
  end
end

Then('I should be redirected to the Google authorization page') do
  expect(page.status_code).to eq(302)

    authorization_url = URI.parse(page.response_headers.fetch('location'))

    expect(authorization_url.scheme).to eq('https')
    expect(authorization_url.host).to eq('accounts.google.com')

    @oauth_state = URI.decode_www_form(
        authorization_url.query
    ).to_h.fetch('state')

    expect(@oauth_state).not_to be_empty

    page.driver.options[:follow_redirects] = true
end

When('I grant SyllaBuddy permission to access my Google Calendar') do
  visit google_calendar_callback_path(code: "fake_authorization_code", state: @oauth_state)
end

Then('I should be redirected back to SyllaBuddy') do
  expected_path =
        if GoogleCalendarConnection.exists?(user: @user)
            google_calendar_connection_path
        else
            new_google_calendar_connection_path
        end

    expect(page).to have_current_path(expected_path)
end

Then('my Google Calendar account should be successfully connected to SyllaBuddy') do
  connection = GoogleCalendarConnection.find_by(user: @user)
  expect(connection).not_to be_nil
  expect(connection.access_token).to be_present
  expect(connection.refresh_token).to be_present
end

When('I deny SyllaBuddy permission to access my Google Calendar') do
  visit google_calendar_callback_path(error: "access_denied", state: @oauth_state)
end

Then('my Google Calendar account should remain disconnected') do
  expect(GoogleCalendarConnection.exists?(user: @user)).to be false
end

Then('no duplicate Google Calendar connection should be created') do
  connections = GoogleCalendarConnection.where(user: @user)
  expect(connections.count).to eq(1)
  expect(connections.first.id).to eq(@calendar_connection.id)
end

After('@google_calendar_sync') do
  travel_back
end
