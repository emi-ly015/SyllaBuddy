require "rails_helper"

RSpec.describe "Review chat limits and errors", type: :request do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:client) { double("chatbot client", respond: { reply: "Thanks!", actions: [] }) }

  def student(tier = "free")
    User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123", tier: tier)
  end

  def syllabus_for(user)
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  def use_up_messages(user, syllabus, count)
    count.times { ChatMessage.create!(user: user, syllabus: syllabus, sender: "student", content: "Hi", status: "answered") }
  end

  before { ReviewChatbot.client = client }
  after { ReviewChatbot.client = nil }

  it "shows how many messages are left this month" do
    user = student
    sign_in user

    get syllabus_chat_messages_path(syllabus_for(user))

    expect(response.body).to include("10 messages left this month")
  end

  it "rejects an empty message without calling the chatbot" do
    user = student
    syllabus = syllabus_for(user)
    sign_in user

    expect { post syllabus_chat_messages_path(syllabus), params: { content: "  " } }.not_to change(ChatMessage, :count)

    expect(client).not_to have_received(:respond)
    follow_redirect!
    expect(response.body).to include("Message cannot be empty", "10 messages left this month")
  end

  it "shows an error and keeps the message count when the chatbot fails" do
    allow(client).to receive(:respond).and_raise(StandardError, "Gemini request timed out")
    user = student
    syllabus = syllabus_for(user)
    sign_in user

    post syllabus_chat_messages_path(syllabus), params: { content: "Are these correct?" }

    follow_redirect!
    expect(response.body).to include("The chatbot could not respond. Please try again.", "10 messages left this month")
  end

  context "when a free student has used all 10 messages" do
    it "blocks new messages, disables the box and offers Pro" do
      user = student
      syllabus = syllabus_for(user)
      use_up_messages(user, syllabus, 10)
      sign_in user

      expect { post syllabus_chat_messages_path(syllabus), params: { content: "One more" } }.not_to change(ChatMessage, :count)
      expect(client).not_to have_received(:respond)

      get syllabus_chat_messages_path(syllabus)
      expect(response.body).to include("You have reached your monthly message limit", "Upgrade to Pro", "disabled")
    end
  end

  context "when a pro student has used all 200 messages" do
    it "shows when the limit resets instead of offering Pro" do
      user = student("pro")
      syllabus = syllabus_for(user)
      use_up_messages(user, syllabus, 200)
      sign_in user

      get syllabus_chat_messages_path(syllabus)

      expect(response.body).to include("You have reached your monthly message limit",
                                        Date.current.next_month.beginning_of_month.strftime("%B %-d, %Y"))
      expect(response.body).not_to include("Upgrade to Pro")
    end
  end
end
