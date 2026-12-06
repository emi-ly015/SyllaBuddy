require "rails_helper"

RSpec.describe "Syllabi", type: :request do
  include ActiveJob::TestHelper

  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  def student(tier = "free")
    User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123", subscription_tier: tier)
  end

  def upload(filename, content_type = "application/pdf")
    file = Rack::Test::UploadedFile.new(Rails.root.join("features/fixtures", filename), content_type)
    post syllabi_path, params: { syllabus: { course_id: course.id, file: file } }
  end

  def existing_syllabi(user, count)
    count.times do
      Syllabus.create!(user: user, course: course, status: "completed",
                       file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
    end
  end

  describe "GET /syllabi/new" do
    it "redirects a visitor to the sign-in page" do
      get new_syllabus_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "shows the upload form to a signed-in student" do
      sign_in student
      course

      get new_syllabus_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Syllabus PDF", "Upload Syllabus", "CS-UY 4513")
    end
  end

  describe "POST /syllabi" do
    let(:user) { student }

    before { sign_in user }

    it "saves the syllabus, queues extraction and redirects to the status page" do
      expect { upload("syllabus.pdf") }.to change(Syllabus, :count).by(1)

      expect(ExtractSyllabusEventsJob).to have_been_enqueued.with(Syllabus.last)
      expect(response).to redirect_to(syllabus_path(Syllabus.last))
    end

    it "rejects a file that is not a PDF" do
      expect { upload("notes.txt", "text/plain") }.not_to change(Syllabus, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Syllabus must be a PDF file", "Upload Syllabus")
    end

    it "rejects an empty PDF" do
      expect { upload("empty.pdf") }.not_to change(Syllabus, :count)

      expect(response.body).to include("The PDF file is empty")
    end

    context "when a free student has used all 3 uploads" do
      before { existing_syllabi(user, 3) }

      it "blocks the upload and offers Pro" do
        expect { upload("syllabus.pdf") }.not_to change(Syllabus, :count)

        expect(response.body).to include("You have reached your monthly upload limit", "Upgrade to Pro")
      end
    end

    context "when a pro student has used all 15 uploads" do
      let(:user) { student("pro") }

      before { existing_syllabi(user, 15) }

      it "blocks the upload and shows when the limit resets" do
        expect { upload("syllabus.pdf") }.not_to change(Syllabus, :count)

        expect(response.body).to include("You have reached your monthly upload limit",
                                          Date.current.next_month.beginning_of_month.strftime("%B %-d, %Y"))
        expect(response.body).not_to include("Upgrade to Pro")
      end
    end
  end

  describe "GET /syllabi/:id" do
    it "shows the extraction status of my syllabus" do
      user = student
      existing_syllabi(user, 1)
      Syllabus.last.update!(status: "processing")
      sign_in user

      get syllabus_path(Syllabus.last)

      expect(response.body).to include("syllabus-status", "Processing")
    end

    it "does not show another student's syllabus" do
      owner = student
      existing_syllabi(owner, 1)
      sign_in User.create!(first_name: "Other", last_name: "Student", email: "other@nyu.edu", password: "password123")

      get syllabus_path(Syllabus.last)

      expect(response).to have_http_status(:not_found)
    end
  end
end
