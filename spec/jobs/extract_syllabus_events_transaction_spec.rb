require "rails_helper"

RSpec.describe ExtractSyllabusEventsJob, type: :job do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "processing",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end
  let(:exam_time) { Time.zone.parse("2026-12-15 10:00") }
  let(:midterm) { { event_name: "Midterm Exam", event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00") } }
  let(:broken_final) { { event_name: "Final Exam", event_type: "exam", event_time: exam_time, end_time: exam_time - 1.hour } }
  let(:final) { { event_name: "Final Exam", event_type: "exam", event_time: exam_time } }

  after { GeminiSyllabusExtractor.client = nil }

  it "saves no events when one of the events cannot be saved" do
    GeminiSyllabusExtractor.client = double("gemini client", extract_events: [ midterm, broken_final ])

    described_class.perform_now(syllabus)

    expect(syllabus.reload).to be_failed
    expect(syllabus.events).to be_empty
  end

  it "does not save the same event twice when the student retries" do
    GeminiSyllabusExtractor.client = double("gemini client", extract_events: [ midterm, broken_final ])
    described_class.perform_now(syllabus)

    GeminiSyllabusExtractor.client = double("gemini client", extract_events: [ midterm, final ])
    described_class.perform_now(syllabus)

    expect(syllabus.events.pluck(:event_name)).to contain_exactly("Midterm Exam", "Final Exam")
  end
end
