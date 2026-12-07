require "rails_helper"

RSpec.describe User, type: :model do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:user) { User.create!(first_name: "User", last_name: "Pro", email: "pro@nyu.edu", password: "password123", tier: "pro") }

  def send_chat_messages(count)
    syllabus = Syllabus.create!(user: user, course: course, status: "completed",
                                file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
    count.times { ChatMessage.create!(user: user, syllabus: syllabus, sender: "student", content: "Hi", status: "answered") }
  end

  def use_assistant(count)
    count.times { AssistantRequest.create!(user: user, kind: "cold_email", status: "answered") }
  end

  it "counts chatbot messages and assistant requests toward the same 200 AI messages" do
    send_chat_messages(1)
    use_assistant(1)

    expect(user.ai_messages_left).to eq(198)
    expect(user.chatbot_messages_left).to eq(198)
  end

  it "blocks the assistant after 200 chatbot messages" do
    send_chat_messages(200)

    expect(user.can_send_ai_message?).to be(false)
  end

  it "blocks the chatbot after 200 assistant requests" do
    use_assistant(200)

    expect(user.can_send_chatbot_message?).to be(false)
  end
end
