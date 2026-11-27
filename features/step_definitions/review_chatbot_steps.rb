module ReviewChatbotHelpers
  def chatbot_client
    @chatbot_client ||= FakeReviewChatbotClient.new
  end

  def use_chatbot_client(client)
    @chatbot_client = client
    ReviewChatbot.client = client
  end

  def chatbot_action(row)
    { action: row["action"] }.merge(event_attributes(row)).compact
  end

  def create_events(syllabus, rows)
    rows.each do |row|
      Event.create!(event_attributes(row).merge(user: syllabus.user, course: syllabus.course, syllabus: syllabus))
    end
  end

  def open_review_chat(syllabus)
    ReviewChatbot.client = chatbot_client
    visit syllabus_chat_messages_path(syllabus)
  end
end

World(ReviewChatbotHelpers)

Given("I have a completed syllabus for {string} with these events:") do |course_code, table|
  syllabus = create_syllabus("syllabus.pdf", course_code, status: "completed")
  create_events(syllabus, table.hashes)
end

Given("I have a completed syllabus for {string} with no events") do |course_code|
  create_syllabus("syllabus.pdf", course_code, status: "completed")
end

Given("another student has a completed syllabus for {string}") do |course_code|
  other_student = User.create!(
    first_name: "Other",
    last_name: "Student",
    email: "other@nyu.edu",
    password: "password123",
    role: "student",
    subscription_tier: "free"
  )
  @other_syllabus = create_syllabus("syllabus.pdf", course_code, status: "completed", user: other_student)
  create_events(@other_syllabus, [ { "title" => "Midterm Exam", "date" => "2026-10-15", "time" => "10:00 AM", "type" => "exam" } ])
end

Given("the chatbot will reply {string} and make these changes:") do |reply, table|
  use_chatbot_client(FakeReviewChatbotClient.new(reply: reply, actions: table.hashes.map { |row| chatbot_action(row) }))
end

Given("the chatbot will reply {string}") do |reply|
  use_chatbot_client(FakeReviewChatbotClient.new(reply: reply))
end

Given("the chatbot will fail to respond") do
  use_chatbot_client(FakeReviewChatbotClient.new(error: "Gemini request timed out"))
end

Given("I have already sent {int} chatbot messages this month") do |count|
  count.times do |i|
    ChatMessage.create!(user: @user, syllabus: latest_syllabus, sender: "student", content: "Message #{i + 1}", status: "answered")
  end
end

Given("I am on the review chat for my latest syllabus") do
  open_review_chat(latest_syllabus)
end

When("I open the review chat for my latest syllabus( again)") do
  open_review_chat(latest_syllabus)
end

When("I open the review chat for the other student's syllabus") do
  open_review_chat(@other_syllabus)
end

When("I send the message {string}") do |message|
  fill_in "Message", with: message
  click_button "Send"
end

When("I send an empty message") do
  fill_in "Message", with: ""
  click_button "Send"
end

Then("the chatbot should say {string}") do |text|
  expect(page).to have_css(".chat-message.chatbot", text: text)
end

Then("I should see my message {string} in the chat") do |text|
  expect(page).to have_css(".chat-message.student", text: text)
end

Then("the chatbot should not have been called") do
  expect(chatbot_client.calls).to eq(0)
end

Then("I should see the event {string}") do |title|
  expect(page).to have_css(".extracted-event", text: title)
end

Then("I should not see the event {string}") do |title|
  expect(page).to have_no_css(".extracted-event", text: title)
end

Then("the message box should be disabled") do
  expect(page).to have_field("Message", disabled: true)
end
