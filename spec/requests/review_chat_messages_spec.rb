require "rails_helper"

RSpec.describe "Review chat messages", type: :request do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:student) { User.create!(first_name: "Test", last_name: "Student", email: "student@nyu.edu", password: "password123") }
  let(:client) { double("chatbot client", respond: { reply: "Great, I confirmed all of your events.", actions: [ { action: "confirm_all" } ] }) }

  def syllabus_for(user, status: "completed")
    Syllabus.create!(user: user, course: course, status: status,
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  def send_message(syllabus, content)
    post syllabus_chat_messages_path(syllabus), params: { content: content }
  end

  before { ReviewChatbot.client = client }
  after { ReviewChatbot.client = nil }

  describe "POST /syllabi/:syllabus_id/chat_messages" do
    it "redirects a visitor to the sign-in page" do
      send_message(syllabus_for(student), "Hi")

      expect(response).to redirect_to(new_user_session_path)
    end

    context "when signed in" do
      before { sign_in student }

      it "saves the conversation, applies the changes and shows the chat again" do
        syllabus = syllabus_for(student)
        event = Event.create!(user: student, course: course, syllabus: syllabus, event_name: "Midterm Exam",
                              event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00"))

        expect { send_message(syllabus, "Yes, they are all correct") }.to change(ChatMessage, :count).by(2)

        expect(response).to redirect_to(syllabus_chat_messages_path(syllabus))
        expect(event.reload).to be_confirmed

        follow_redirect!
        expect(response.body).to include("Yes, they are all correct", "Great, I confirmed all of your events.", "Confirmed")
      end

      it "does not let me chat about another student's syllabus" do
        other = User.create!(first_name: "Other", last_name: "Student", email: "other@nyu.edu", password: "password123")

        expect { send_message(syllabus_for(other), "Hi") }.not_to change(ChatMessage, :count)

        expect(response).to redirect_to(root_path)
        expect(client).not_to have_received(:respond)
      end

      it "does not call the chatbot while the syllabus is still processing" do
        syllabus = syllabus_for(student, status: "processing")

        expect { send_message(syllabus, "Hi") }.not_to change(ChatMessage, :count)

        expect(response).to redirect_to(syllabus_chat_messages_path(syllabus))
        expect(client).not_to have_received(:respond)
      end
    end
  end
end
