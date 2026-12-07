require "rails_helper"

RSpec.describe ChatMessage, type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  it "is valid from the student or the chatbot" do
    expect(ChatMessage.new(user: user, syllabus: syllabus, sender: "student", content: "Hi")).to be_valid
    expect(ChatMessage.new(user: user, syllabus: syllabus, sender: "chatbot", content: "Hello")).to be_valid
  end

  it "rejects any other sender" do
    message = ChatMessage.new(user: user, syllabus: syllabus, sender: "teacher", content: "Hi")

    expect(message).not_to be_valid
  end

  it "belongs to a syllabus" do
    message = ChatMessage.new(user: user, sender: "student", content: "Hi")

    expect(message).not_to be_valid
  end

  it "is listed in the order it was sent" do
    first = ChatMessage.create!(user: user, syllabus: syllabus, sender: "student", content: "First")
    second = ChatMessage.create!(user: user, syllabus: syllabus, sender: "chatbot", content: "Second")

    expect(syllabus.chat_messages).to eq([ first, second ])
  end
end
