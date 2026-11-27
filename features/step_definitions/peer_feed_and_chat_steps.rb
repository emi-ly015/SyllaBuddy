# Peer Feed and chat step definitions
# Charlotte Shi

# User story 1

# create a post
When('I create a post {string} with {string} visibility') do |string, string2|
    visit new_post_path
    fill_in "Content", with: string
    select string2, from: "Visibility"
    click_button "Create Post"
end

# check whether a friend can view the post
Then('the post {string} should be visible to {string}') do |string, string2|
    Capybara.reset_sessions!
    step "I am logged in as \"#{string2}\""
    visit feed_path
    expect(page).to have_content(string)
end


Then('no new post should be published by {string}') do |string|
    user = student(string)
    expect(user.posts.count).to eq(0)
end

Given('{string} has published a {string} post {string}') do |string, string2, string3|
    Post.create!(
        user: student(string),
        content: string3,
        visibility: string2,
    )
end

When('I report the post {string} for {string}') do |string, string2|
    post = Post.find_by(content: string)
    visit post_path(post)
    click_link "Report"
    fill_in "Reason", with: string2
    click_button "Submit Report"
end


# story 2

When('I visit my feed') do
    visit feed_path
end

# Then('I should not see {string}') do |string|
#   expect(page).not_to have_content(string)
# end 
# in common_steps.rb


# story 3
When('I send a private message {string} to {string}') do |string, string2|
    user = student(string2)
    visit user_messages_path(user)
    fill_in "Message", with: string
    click_button "Send Message"
end

Then('the message {string} should be visible to {string}') do |string, string2|
    message = Message.find_by(content: string, sender: student(string2))

    Capybara.reset_sessions!
    step "I am logged in as \"#{string2}\""
    user = student(string2)
    visit user_messages_path(user)
    expect(page).to have_content(string)
end

Then('no message should be sent from {string} to {string}') do |string, string2|
    message = Message.find_by(content: string, sender: student(string2))
    expect(message).to be_nil
end

Given('{string} is a free user') do |string|
    user = student(string)
    user.update!(subscription_status: "free")
end

Given('{string} has reached the AI suggestion limit') do |string|
    user = student(string)
    userage = AIUsage.find_or_create_by(user: user)
    uage.suggestion_count = AIUsage::SUGGESTION_LIMIT
    uage.save!
end

When('I request an AI message suggestion for {string}') do |string|
    user = student(string)
    visit ai_suggestions_path(user)
    click_button "Request AI Suggestion"
end
