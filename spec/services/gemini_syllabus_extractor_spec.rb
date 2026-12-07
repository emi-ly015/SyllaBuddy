require "rails_helper"

RSpec.describe "GeminiSyllabusExtractor", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:pdf_path) { Rails.root.join("features/fixtures/syllabus.pdf") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "processing",
                     file: { io: File.open(pdf_path), filename: "syllabus.pdf", content_type: "application/pdf" })
  end
  let(:events) { [ { event_name: "Midterm Exam", event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00") } ] }

  after { GeminiSyllabusExtractor.client = nil }

  it "sends the syllabus PDF to Gemini and returns the extracted events" do
    client = double("gemini client", extract_events: events)
    GeminiSyllabusExtractor.client = client

    expect(GeminiSyllabusExtractor.extract(syllabus)).to eq(events)
    expect(client).to have_received(:extract_events).with(File.binread(pdf_path))
  end
end
