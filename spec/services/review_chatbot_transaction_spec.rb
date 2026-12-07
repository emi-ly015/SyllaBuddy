require "rails_helper"

RSpec.describe "ReviewChatbot#reply_to with several event changes" do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end
  let(:midterm_time) { Time.zone.parse("2026-10-15 10:00") }
  let!(:midterm) { syllabus.events.create!(user: user, event_name: "Midterm Exam", event_type: "exam", event_time: midterm_time) }
  let(:actions) do
    [
      { action: "update", event_name: "Midterm Exam", event_time: Time.zone.parse("2026-10-20 10:00") },
      { action: "add", event_name: "Final Exam", event_type: "exam", event_time: midterm_time, end_time: midterm_time - 1.hour }
    ]
  end

  before { ReviewChatbot.client = double("chatbot client", respond: { reply: "Done!", actions: actions }) }
  after { ReviewChatbot.client = nil }

  it "keeps every event unchanged when one of the changes fails" do
    expect { ReviewChatbot.new(syllabus).reply_to("Move the midterm and add an exam") }.to raise_error(ReviewChatbot::Error)

    expect(midterm.reload.event_time).to eq(midterm_time)
    expect(syllabus.events.count).to eq(1)
  end

  it "marks my message as failed and saves no chatbot reply when a change fails" do
    expect { ReviewChatbot.new(syllabus).reply_to("Move the midterm and add an exam") }.to raise_error(ReviewChatbot::Error)

    expect(syllabus.chat_messages.pluck(:sender, :status)).to eq([ [ "student", "failed" ] ])
  end
end
