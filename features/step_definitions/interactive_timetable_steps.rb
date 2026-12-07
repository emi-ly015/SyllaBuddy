# The route names (user_timetable_path, event_path, edit_event_path,
# meeting_invitations_path), form labels, and page elements (.invitation)
# don't exist yet. Our views and routes must use these names, or these steps
# must be updated.

TIMETABLE_PASSWORD = "password123"

def find_user(name)
  first, last = name.split(" ", 2)
  User.find_by!(first_name: first, last_name: last)
end

def find_event(title)
  Event.find_by!(event_name: title)
end

Given("the user {string} exists") do |name|
  first, last = name.split(" ", 2)
  User.create!(first_name: first, last_name: last, password: TIMETABLE_PASSWORD,
               email: "#{first}#{last}@nyu.edu".downcase)
end

Given("I log in as {string}") do |name|
  @me = find_user(name)
  visit new_user_session_path
  fill_in "Email", with: @me.email
  fill_in "Password", with: TIMETABLE_PASSWORD
  click_button "Log in"
end

Given("I open my timetable") do
  visit user_timetable_path(@me)
end

When("I follow the {string} link") do |label|
  click_link label
end

When("I set the event {string} to {string}") do |field, value|
  fill_in field, with: value
end

When("I click the {string} button") do |label|
  click_button label
end

Then("the page should show {string}") do |text|
  expect(page).to have_content(text)
end

Given("{string} owns the event {string}") do |name, title|
  start = Time.current.beginning_of_week + 1.day + 10.hours
  Event.create!(user: find_user(name), event_name: title,
                start_time: start, end_time: start + 1.hour)
end

When("I open the edit page of the event {string}") do |title|
  visit edit_event_path(find_event(title))
end

Given("{string} is a friend of {string}") do |a, b|
  Friend.create!(user_id: find_user(a).id, friend_id: find_user(b).id, status: "active")
end

When("I invite {string} to the event {string}") do |name, title|
  visit event_path(find_event(title))
  click_link "Invite Friend"
  select name, from: "Friend"
  click_button "Send Invitation"
end

When("I submit an invitation for {string} to the event {string}") do |name, title|
  page.driver.submit :post, meeting_invitations_path,
                     { event_id: find_event(title).id, recipient_id: find_user(name).id }
end

Given("{string} has invited {string} to the event {string}") do |from, to, title|
  MeetingInvitation.create!(event: find_event(title), sender_id: find_user(from).id,
                            recipient_id: find_user(to).id, status: "pending")
end

Given("I open my invitations") do
  visit meeting_invitations_path
end

When("I click {string} on the invitation for {string}") do |label, title|
  within(".invitation", text: title) { click_button label }
end

Then("my timetable should show {string}") do |title|
  visit user_timetable_path(@me)
  expect(page).to have_content(title)
end

Then("my timetable should not show {string}") do |title|
  visit user_timetable_path(@me)
  expect(page).not_to have_content(title)
end

Given("{string} deletes the event {string}") do |name, title|
  Event.find_by!(user: find_user(name), event_name: title).destroy
end

When("I delete the event {string}") do |title|
  visit event_path(find_event(title))
  click_button "Delete Event"
end

When("I try to delete the event {string}") do |title|
  page.driver.submit :delete, event_path(find_event(title)), {}
end

Given("{string} owns the event {string} from {string} to {string}") do |name, title, from, to|
  Event.create!(user: find_user(name), event_name: title,
                start_time: Time.zone.parse(from), end_time: Time.zone.parse(to))
end


