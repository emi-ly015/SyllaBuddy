# Peer Connection step definitions
# Charlotte Shi

# Story 1

# Create a course
Given('a course {string} exists') do |string|
    Course.create!(course_code: string, course_name: string)
end

Given('{string} is currently enrolled in {string}') do |string, string2|
    # pending # Write code here that turns the phrase above into concrete actions
    user = student(string)
    course = Course.find_by!(course_code: string2)
    Enrollment.create!(user: user, course: course, status: "current")
end

Given('{string} previously took {string}') do |string, string2|
    # pending # Write code here that turns the phrase above into concrete actions
    user = student(string)
    course = Course.find_by!(course_code: string2)
    Enrollment.create!(user: user, course: course, status: "completed")
end

When('I search for the course {string}') do |string|
    # pending # Write code here that turns the phrase above into concrete actions
    visit peer_connections_path
    fill_in "search", with: string
    click_button "Search"
end

Then('I should see a link to create a new course') do
    expect(page).to have_link("Create New Course", href: new_course_path)
end


# user story 2
Given('{string} has visited the profile of {string}') do |string, string2|
    ProfileVisit.create!(
        visitor: student(string),
        visited: student(string2),
        visited_at: Time.current)
end

When('I visit my visitor history page') do
    visit profile_visits_path
end

When('I visit the visitor history page of {string}') do |string|
    user = student(string)
    visit user_profile_visits_path(user)
end


# user story 3

When('I follow the profile link of {string}') do |string|
    within("#peer_search_results") do
        click_link string
    end
end

Then('I should not see {string} in the peer search results') do |string|
    within("#peer_search_results") do
        expect(page).not_to have_content(string)
    end
end

Then('I should see {string} next to {string}') do |string, string2|
    user = student(string2)
    within("#peer_#{user.id}") do
        expect(page).to have_content(string)
    end
end

Then('I should not see {string} next to {string}') do |string, string2|
    user = student(string2)
    within("#peer_#{user.id}") do
        expect(page).not_to have_content(string)
    end
end
