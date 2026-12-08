require "rails_helper"

RSpec.describe "Calendar synchronization", type: :request do
  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let(:event) do
    Event.create!(user: user, event_name: "Software Engineering Exam", event_type: "exam",
      event_time: Time.zone.local(2026, 12, 21, 10, 30), location: "2 MTC")
  end

  let(:connection) do
    GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com",
      access_token: "fake_access_token", refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now)
  end

  let(:calendar_service) { instance_double(GoogleCalendarService) }
  let(:sync_path) { event_calendar_sync_path(event) }

  before do
    allow(GoogleCalendarService).to receive(:new).and_return(calendar_service)

    allow(calendar_service).to receive(:create_event).and_return("google_event_123")
  end

  describe "POST /events/:event_id/calendar_sync" do
    it "requires the user to sign in" do
      expect(calendar_service).not_to receive(:create_event)

      post sync_path

      expect(response).to redirect_to(new_user_session_path)
      expect(event.reload.google_calendar_event_id).to be_nil
    end

    context "when the user is signed in" do
      before do
        sign_in user
      end

      it "does not synchronize another user's event" do
        other_user = User.create!(email: "other-student@nyu.edu", password: "password123")

        event.update!(user: other_user)
        connection

        expect(calendar_service).not_to receive(:create_event)

        post sync_path

        expect(response).to have_http_status(:not_found)
        expect(event.reload.google_calendar_event_id).to be_nil
      end

      it "rejects an unconfirmed event extracted from a syllabus" do
        connection

        course = Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering")
        syllabus = Syllabus.create!(user: user, course: course, status: "completed",
          file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })

        event.update!(syllabus: syllabus, course: course, confirmed: false)

        expect(calendar_service).not_to receive(:create_event)

        post sync_path

        expect(response).to redirect_to(event_path(event))
        expect(flash[:alert]).to eq("Only confirmed events can be synced to Google Calendar.")
        expect(event.reload.google_calendar_event_id).to be_nil
      end

      it "synchronizes a manually created event without confirmation" do
        connection

        post sync_path

        expect(event.reload.google_calendar_event_id).to eq("google_event_123")
        expect(response).to redirect_to(event_path(event))
      end

      it "prompts the user to connect their Google Calendar account" do
        event.update!(confirmed: true)

        expect(calendar_service).not_to receive(:create_event)

        post sync_path

        expect(response).to redirect_to(new_google_calendar_connection_path)
        expect(flash[:alert]).to eq("A Google Calendar account has not been connected. Would you like to connect your account?")
        expect(event.reload.google_calendar_event_id).to be_nil
      end

      it "synchronizes confirmed events for Free and Pro users" do
        connection
        event.update!(confirmed: true)
        expect(GoogleCalendarService).to receive(:new).with(connection: connection).twice.and_return(calendar_service)
        expect(calendar_service).to receive(:create_event).with(event).twice.and_return("google_event_123")

        [ "free", "pro" ].each do |tier|
          user.update!(tier: tier)
          event.update!(google_calendar_event_id: nil)

          post sync_path

          expect(event.reload.google_calendar_event_id).to eq("google_event_123")
          expect(response).to redirect_to(event_path(event))
          expect(flash[:notice]).to eq("Event synced to Google Calendar successfully.")
        end
      end

      it "prevents duplicate synchronization" do
        connection
        event.update!(confirmed: true, google_calendar_event_id: "existing_google_event_123")

        expect(calendar_service).not_to receive(:create_event)

        post sync_path

        expect(response).to redirect_to(event_path(event))
        expect(event.reload.google_calendar_event_id).to eq("existing_google_event_123")
        expect(flash[:notice]).to eq("This event has already been synced to Google Calendar.")
      end

      it "displays an error when synchronization fails" do
        connection
        event.update!(confirmed: true)

        allow(calendar_service).to receive(:create_event).and_raise(GoogleCalendarService::Error)

        post sync_path

        expect(response).to redirect_to(event_path(event))
        expect(event.reload.google_calendar_event_id).to be_nil
        expect(flash[:alert]).to eq("Unable to sync this event to Google Calendar. Please try again.")
      end
    end
  end
end
