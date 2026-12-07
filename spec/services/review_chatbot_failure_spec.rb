require "rails_helper"

RSpec.describe "ReviewChatbot#reply_to message status" do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  after { ReviewChatbot.client = nil }

  it "marks the student's message as answered when the chatbot replies" do
    ReviewChatbot.client = double("chatbot client", respond: { reply: "Thanks!", actions: [] })

    ReviewChatbot.new(syllabus).reply_to("Looks good")

    expect(syllabus.chat_messages.find_by(sender: "student").status).to eq("answered")
  end

  it "marks the student's message as failed and saves no reply when the chatbot fails" do
    client = double("chatbot client")
    allow(client).to receive(:respond).and_raise(StandardError, "Gemini request timed out")
    ReviewChatbot.client = client

    expect { ReviewChatbot.new(syllabus).reply_to("Are these correct?") }.to raise_error(ReviewChatbot::Error)

    expect(syllabus.chat_messages.pluck(:sender, :status)).to eq([ [ "student", "failed" ] ])
  end
end
