# Route names (friends_path, user_path, user_timetable_path) and page elements
# (.friend-row, #friends_list, #incoming_requests_list) don't exist yet.
# Our views and routes must use these names, or these steps must be updated.

PASSWORD = "password123"

def student(name)
  first, last = name.split(" ", 2)
  User.find_by!(first_name: first, last_name: last)
end

Given("a student {string} exists") do |name|
  first, last = name.split(" ", 2)
  User.create!(first_name: first, last_name: last, password: PASSWORD,
               email: "#{first}#{last}@nyu.edu".downcase)
end

Given("I am signed in as {string}") do |name|
  visit new_user_session_path
  fill_in "Email", with: student(name).email
  fill_in "Password", with: PASSWORD
  click_button "Log in"
end

Given("I visit the profile page of {string}") do |name|
  visit user_path(student(name))
end

When("I press the {string} button") do |label|
  click_button label
end

Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

When("I submit a friend request for {string}") do |name|
  page.driver.submit :post, friends_path, { friend_id: student(name).id }
end

Given("{string} has sent {string} a friend request") do |from, to|
  Friend.create!(user_id: student(from).id, friend_id: student(to).id, status: "pending")
end

Given("I visit the friends page") do
  visit friends_path
end

When("I press {string} next to {string}") do |label, name|
  within(".friend-row", text: name) { click_button label }
end

Then("I should see {string} in the {string} list") do |name, list|
  within("##{list.tr(' ', '_')}_list") { expect(page).to have_content(name) }
end

Then("I should not see {string} in the {string} list") do |name, list|
  within("##{list.tr(' ', '_')}_list") { expect(page).not_to have_content(name) }
end

When("I accept the friend request from {string} to {string}") do |from, to|
  request = Friend.find_by!(user_id: student(from).id, friend_id: student(to).id)
  page.driver.submit :patch, friend_path(request), {}
end

Given("{string} cancels the friend request to {string}") do |from, to|
  Friend.where(user_id: student(from).id, friend_id: student(to).id).destroy_all
end

Given("{string} and {string} are friends") do |a, b|
  Friend.create!(user_id: student(a).id, friend_id: student(b).id, status: "active")
end

Given("{string} has an event {string}") do |name, title|
  start = Time.current.beginning_of_week + 1.day + 10.hours
  Event.create!(user: student(name), event_name: title, event_type: "personal",
                start_time: start, end_time: start + 1.hour)
end

When("I follow {string} next to {string}") do |label, name|
  within(".friend-row", text: name) { click_link label }
end

Then("I should be on the timetable page of {string}") do |name|
  expect(page).to have_current_path(user_timetable_path(student(name)))
end

When("I visit the timetable page of {string}") do |name|
  visit user_timetable_path(student(name))
end

When("I try to remove {string} as a friend") do |name|
  page.driver.submit :delete, friend_path(student(name).id), {}
end
