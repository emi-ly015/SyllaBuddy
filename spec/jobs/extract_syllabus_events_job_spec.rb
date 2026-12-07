require "rails_helper"

RSpec.describe ExtractSyllabusEventsJob, type: :job do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "processing",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  after { GeminiSyllabusExtractor.client = nil }

  it "marks the syllabus as completed when extraction succeeds" do
    GeminiSyllabusExtractor.client = double("gemini client", extract_events: [])

    described_class.perform_now(syllabus)

    expect(syllabus.reload.status).to eq("completed")
  end

  it "marks the syllabus as failed and saves the error when extraction fails" do
    client = double("gemini client")
    allow(client).to receive(:extract_events).and_raise(StandardError, "Gemini request timed out")
    GeminiSyllabusExtractor.client = client

    described_class.perform_now(syllabus)

    expect(syllabus.reload.status).to eq("failed")
    expect(syllabus.error_message).to eq("Gemini request timed out")
  end
end
