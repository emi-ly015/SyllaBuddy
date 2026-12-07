require "rails_helper"

RSpec.describe "Syllabus extraction status", type: :request do
  include ActiveJob::TestHelper

  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }

  def syllabus_with_status(status, owner: user)
    Syllabus.create!(user: owner, course: course, status: status,
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  before { sign_in user }

  describe "GET /syllabi/:id" do
    it "shows an error and a Retry button when extraction failed" do
      get syllabus_path(syllabus_with_status("failed"))

      expect(response.body).to include("Failed", "We could not extract events from this syllabus", "Retry")
    end

    it "hides the Retry button while extraction is processing" do
      get syllabus_path(syllabus_with_status("processing"))

      expect(response.body).to include("Processing")
      expect(response.body).not_to include("Retry")
    end
  end

  describe "POST /syllabi/:id/retry" do
    it "queues the extraction again for a failed syllabus" do
      syllabus = syllabus_with_status("failed")

      post retry_syllabus_path(syllabus)

      expect(response).to redirect_to(syllabus_path(syllabus))
      expect(syllabus.reload.status).to eq("processing")
      expect(ExtractSyllabusEventsJob).to have_been_enqueued.with(syllabus)
    end

    it "does not queue another extraction while one is processing" do
      syllabus = syllabus_with_status("processing")

      post retry_syllabus_path(syllabus)

      expect(response).to redirect_to(syllabus_path(syllabus))
      expect(ExtractSyllabusEventsJob).not_to have_been_enqueued
    end

    it "does not let me retry another student's syllabus" do
      other = User.create!(first_name: "Other", last_name: "Student", email: "other@nyu.edu", password: "password123")
      syllabus = syllabus_with_status("failed", owner: other)

      post retry_syllabus_path(syllabus)

      expect(response).to have_http_status(:not_found)
      expect(ExtractSyllabusEventsJob).not_to have_been_enqueued
    end
  end
end
