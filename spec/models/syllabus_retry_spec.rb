require "rails_helper"

RSpec.describe Syllabus, type: :model do
  include ActiveJob::TestHelper

  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  def syllabus_with_status(status)
    Syllabus.create!(user: user, course: course, status: status, error_message: "Gemini request timed out",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  it "starts a failed extraction again" do
    syllabus = syllabus_with_status("failed")

    expect(syllabus.retry_extraction).to be(true)
    expect(syllabus.reload.status).to eq("processing")
    expect(syllabus.error_message).to be_nil
    expect(ExtractSyllabusEventsJob).to have_been_enqueued.with(syllabus)
  end

  it "does not start a second extraction while one is processing" do
    syllabus = syllabus_with_status("processing")

    expect(syllabus.retry_extraction).to be(false)
    expect(ExtractSyllabusEventsJob).not_to have_been_enqueued
  end
end
