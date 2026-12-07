require "rails_helper"

RSpec.describe "Review chats", type: :request do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:student) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }

  def syllabus_for(user, status: "completed")
    Syllabus.create!(user: user, course: course, status: status,
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  describe "GET /syllabi/:syllabus_id/chat_messages" do
    it "redirects a visitor to the sign-in page" do
      get syllabus_chat_messages_path(syllabus_for(student))

      expect(response).to redirect_to(new_user_session_path)
    end

    context "when signed in" do
      before { sign_in student }

      it "lists the extracted events and asks whether they are correct" do
        syllabus = syllabus_for(student)
        Event.create!(user: student, course: course, syllabus: syllabus, event_name: "Midterm Exam",
                      event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00"))

        get syllabus_chat_messages_path(syllabus)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Are these events correct?", "Midterm Exam", "2026-10-15", "10:00 AM", "exam", "Send")
      end

      it "says there is nothing to review when no events were extracted" do
        get syllabus_chat_messages_path(syllabus_for(student))

        expect(response.body).to include("There are no events to review for this syllabus.")
      end

      it "hides the message box while the syllabus is still processing" do
        get syllabus_chat_messages_path(syllabus_for(student, status: "processing"))

        expect(response.body).to include("The review chat will be available after extraction finishes")
        expect(response.body).not_to include("Send")
      end

      it "denies access to another student's syllabus" do
        other = User.create!(first_name: "Other", last_name: "Student", email: "other@nyu.edu", password: "password123")

        get syllabus_chat_messages_path(syllabus_for(other))

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You do not have access to this syllabus")
      end
    end
  end
end
