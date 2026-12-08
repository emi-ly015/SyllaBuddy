# Route names (courses_path), form labels, buttons, and page elements
# (#course_list, .course) don't exist yet. Our views and routes must use
# these names, or these steps must be updated.

COURSE_PASSWORD = "password123"

def member_named(name)
  first, last = name.split(" ", 2)
  User.find_by!(first_name: first, last_name: last)
end

Given("the member {string} exists") do |name|
  first, last = name.split(" ", 2)
  User.create!(first_name: first, last_name: last, password: COURSE_PASSWORD,
               email: "#{first}#{last}@nyu.edu".downcase)
end

Given("I sign in as {string}") do |name|
  visit new_user_session_path
  fill_in "Email", with: member_named(name).email
  fill_in "Password", with: COURSE_PASSWORD
  click_button "Log in"
end

Given("{string} has these courses:") do |name, table|
  table.hashes.each do |row|
    course = Course.find_or_create_by!(course_code: row["course_code"],
                                       semester: row["semester"]) do |c|
      c.course_name = row["course_name"]
      c.subject = row["subject"]
    end
    Enrollment.create!(user: member_named(name), course: course)
  end
end

Given("I am on my courses page") do
  visit courses_path
end

When("I click on {string}") do |label|
  click_on label
end

When("I enter {string} as the {string}") do |value, field|
  fill_in field, with: value
end

When("I click on {string} for the course {string}") do |label, title|
  within(".course", text: title) { click_on label }
end

When("I filter by subject {string}") do |subject|
  select subject, from: "Subject"
  click_on "Apply Filters"
end

When("I switch to the semester {string}") do |semester|
  select semester, from: "Semester"
  click_on "Apply Filters"
end

When("I clear the filters") do
  click_on "Clear Filters"
end

Then("my course list should include {string}") do |title|
  within("#course_list") { expect(page).to have_content(title) }
end

Then("my course list should not include {string}") do |title|
  within("#course_list") { expect(page).not_to have_content(title) }
end

Then("the courses page should say {string}") do |text|
  expect(page).to have_content(text)
end

Then("{string} should still be taking {string}") do |name, title|
  expect(member_named(name).courses.pluck(:course_name)).to include(title)
end

Then("I should not be able to edit {string}") do |field|
  expect(page).not_to have_field(field)
end

Then("I should be able to edit {string}") do |field|
  expect(page).to have_field(field)
end
