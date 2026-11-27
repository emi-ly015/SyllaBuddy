# User Profile Management Step Definitions
# Charlotte Shi

# User Story 1 - Update Profile Information

When("I open my profile edit form") do
    visit edit_user_path(student("Alice Smith"))
end

# Given my academic information is "NYU", "CS", and "Junior"
Given("my academic information is {string}, {string}, and {string}") do |school, major, year|
    student("Alice Smith").update!(
        school: school,
        major: major,
        academic_year: year
    )
end

# When I update my academic information to "NYU", "CS", and "Junior"
When("I update my academic information to {string}, {string}, and {string}") do |school, major, year|
    visit edit_user_path(student("Alice Smith"))
    fill_in "School", with: school
    fill_in "Major", with: major
    fill_in "Academic Year", with: year
    click_button "Save Changes"
end

# Then my profile should display "NYU", "CS", and "Junior"
Then("my profile should display {string}, {string}, and {string}") do |school, major, year|
    expect(page).to have_current_path(user_path(student("Alice Smith")))
    expect(page).to have_content(school)
    expect(page).to have_content(major)
    expect(page).to have_content(year)
end

Then("my saved academic information should be {string}, {string}, and {string}") do |school, major, year|
    # .reload - rereads the record
    user = student("Alice Smith").reload
    expect(user.school).to eq(school)
    expect(user.major).to eq(major)
    expect(user.academic_year.to_s).to eq(year)
end

# User Story 2 - Update Profile Picture

Given("my display name is {string}") do |name|
    student("Alice Smith").update!(display_name: name)
end

When("I update my display name to {string}") do |name|
    visit edit_user_path(student("Alice Smith"))
    fill_in "Display Name", with: name
    click_button "Save Changes"
end

Then("my profile should display the name {string}") do |name|
    expect(page).to have_current_path(user_path(student("Alice Smith")))
    expect(page).to have_content(name)
end

Then("my saved display name should remain {string}") do |name|
    user = student("Alice Smith").reload
    expect(user.display_name).to eq(name)
end

When("I upload a profile picture named {string}") do |filename|
    visit edit_user_path(student("Alice Smith"))
    attach_file("Profile Picture", Rails.root.join("features", "fixtures", filename).to_s)
    click_button "Save Changes"
    @uploaded_filename = filename
end

Then("my profile should display the uploaded profile picture") do
    user = student("Alice Smith").reload
    expect(user.profile_picture.attached?).to be true
    expect(user.profile_picture.filename.to_s).to eq(@uploaded_filename)
    expect(page).to have_css("img#profile_picture")
end

# Sad path
Given("my current profile picture is {string}") do |filename|
    user = student("Alice Smith")
    user.profile_picture.attach(
        io: File.open(Rails.root.join("features", "fixtures", filename)),
        filename: filename,
    )
end

Then("my current profile picture should remain {string}") do |filename|
    user = student("Alice Smith").reload
    expect(user.profile_picture.attached?).to be true
    expect(user.profile_picture.filename.to_s).to eq(filename)
end

Given("I have not uploaded a profile picture") do
    user = student("Alice Smith")
    user.profile_picture.purge if user.profile_picture.attached?
end

When("I view my profile") do
    visit user_path(student("Alice Smith"))
end

Then("my profile should display the default avatar") do
    expect(page).to have_css("img#default_avatar")
end

# User story 3

# enable/disable mutual friends visibility
Given("{string} has enabled mutual friends visibility") do |name|
    student(name).update!(show_mutual_friends: true)
end

Given("{string} has disabled mutual friends visibility") do |name|
    student(name).update!(show_mutual_friends: false)
end

Then("I should see the mutual friends visibility option") do
    expect(page).to have_field("Show mutual friends", type: "checkbox")
end

Then("I should not see the mutual friends list") do
    expect(page).not_to have_css("#mutual_friends_list")
end

# disable visibility
When("I disable mutual friends visibility") do
    uncheck "Show mutual friends"
    click_button "Save Changes"
end

Then("my mutual friends visibility preference should be disabled") do
    user = student("Alice Smith").reload
    expect(user.show_mutual_friends).to be false
end

# change other user's visibility preference
When("I attempt to disable mutual friends visibility for {string}") do |name|
    page.driver.submit :patch, user_path(student(name)), {
        user: { show_mutual_friends: false }
    }
end

Then("the request should be denied") do
    expect(page.status_code).to eq(403)
end

# verify original
Then("{string} should still have mutual friends visibility enabled") do |name|
    user = student(name).reload
    expect(user.show_mutual_friends).to be true
end
