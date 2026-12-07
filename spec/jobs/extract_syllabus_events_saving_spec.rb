require "rails_helper"

RSpec.describe ExtractSyllabusEventsJob, type: :job do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "processing",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end
  let(:extracted) do
    [
      { event_name: "Midterm Exam", event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00") },
      { event_name: "Final Exam", event_type: "exam", event_time: nil }
    ]
  end

  before { GeminiSyllabusExtractor.client = double("gemini client", extract_events: extracted) }
  after { GeminiSyllabusExtractor.client = nil }

  it "saves the extracted events as unconfirmed events of the syllabus" do
    described_class.perform_now(syllabus)

    expect(syllabus.events.pluck(:event_name, :confirmed)).to contain_exactly([ "Midterm Exam", false ], [ "Final Exam", false ])
  end

  it "links each saved event to the student and the course" do
    described_class.perform_now(syllabus)

    expect(syllabus.events.map(&:user).uniq).to eq([ user ])
    expect(syllabus.events.map(&:course).uniq).to eq([ course ])
  end

  it "saves an extracted event without a title so the student can review it" do
    GeminiSyllabusExtractor.client = double("gemini client", extract_events: [ { event_name: nil, event_type: "exam", event_time: nil } ])

    described_class.perform_now(syllabus)

    expect(syllabus.reload).to be_completed
    expect(syllabus.events.first).to be_needs_review
  end
end
