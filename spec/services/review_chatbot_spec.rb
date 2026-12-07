require "rails_helper"

RSpec.describe "ReviewChatbot" do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  describe ".greeting_for" do
    it "asks the student to check the events when there are some" do
      Event.create!(user: user, course: course, syllabus: syllabus, event_name: "Midterm Exam", event_type: "exam", event_time: Time.current)

      expect(ReviewChatbot.greeting_for(syllabus)).to eq("Are these events correct?")
    end

    it "says there is nothing to review when no events were extracted" do
      expect(ReviewChatbot.greeting_for(syllabus)).to eq("There are no events to review for this syllabus.")
    end
  end

  describe ".client" do
    it "can be replaced with a fake client" do
      fake = Object.new
      ReviewChatbot.client = fake

      expect(ReviewChatbot.client).to be(fake)
    ensure
      ReviewChatbot.client = nil
    end
  end
end
