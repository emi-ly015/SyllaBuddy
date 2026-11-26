Given("the course {string} exists") do |course_code|
  Course.create!(course_code: course_code, course_name: course_code)
end

Given("I am signed in as a {string} student") do |tier|
  @user = User.create!(
    first_name: "Test",
    last_name: "Student",
    email: "student@nyu.edu",
    password: "password123",
    role: "student",
    subscription_tier: tier
  )
  visit new_user_session_path
  fill_in "Email", with: @user.email
  fill_in "Password", with: "password123"
  click_button "Log in"
end

Given("I have uploaded {string} for {string}") do |filename, course_code|
  create_syllabus(filename, course_code, status: "processing")
end

Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should not see {string}") do |text|
  expect(page).to have_no_content(text)
end

Then("I should see a {string} button") do |button|
  expect(page).to have_button(button)
end

Then("I should not see a {string} button") do |button|
  expect(page).to have_no_button(button)
end

Then("I should see the date when my upload/message limit resets") do
  reset_date = Date.current.next_month.beginning_of_month
  expect(page).to have_content(reset_date.strftime("%B %-d, %Y"))
end

Then("I should see the following events:") do |table|
  table.hashes.each do |row|
    within(event_row(row["title"])) do
      expect(page).to have_content(row["date"])
      expect(page).to have_content(row["time"])
      expect(page).to have_content(row["type"])
    end
  end
end

Then("every event should be labeled {string}") do |label|
  events = all(".extracted-event")
  expect(events).not_to be_empty
  events.each { |event| expect(event).to have_css(".event-label", text: label) }
end
