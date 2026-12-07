require "rails_helper"

RSpec.describe "Extracted events on the syllabus page", type: :request do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  before { sign_in user }

  it "lists the extracted events with their date, time, type and label" do
    syllabus.events.create!(user: user, event_name: "Midterm Exam", event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00"))
    syllabus.events.create!(user: user, event_name: "Final Exam", event_type: "exam", event_time: nil)

    get syllabus_path(syllabus)

    expect(response.body).to include("Midterm Exam", "2026-10-15", "10:00 AM", "exam", "Unconfirmed")
    expect(response.body).to include("Final Exam", "Needs review")
  end

  it "says no events were found when the extraction found none" do
    get syllabus_path(syllabus)

    expect(response.body).to include("No events found")
  end
end
