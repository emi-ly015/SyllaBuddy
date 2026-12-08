require "rails_helper"
require "google/apis/calendar_v3"

RSpec.describe SyncGoogleCalendarChangesJob, type: :job do
  include ActiveSupport::Testing::TimeHelpers
  include ActiveJob::TestHelper

  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let(:connection) do
    GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com", access_token: "fake_access_token",
    refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now, sync_token: "existing_sync_token")
  end

  let(:start_time) { Time.zone.local(2026, 12, 21, 10, 30) }
  let(:end_time) { start_time + 1.hour }

  let!(:event) do
    Event.create!(user: user, event_name: "Software Engineering Exam", event_type: "exam", event_time: start_time,
      end_time: end_time, location: "2 MTC", google_calendar_event_id: "google_event_123", notifications_enabled: false)
  end

  let(:calendar_service) { instance_double(GoogleCalendarService) }

  let(:remote_event) do
    Google::Apis::CalendarV3::Event.new(id: "google_event_123", summary: event.event_name,
      start: Google::Apis::CalendarV3::EventDateTime.new(date_time: (start_time + 1.hour).iso8601),
      end: Google::Apis::CalendarV3::EventDateTime.new(date_time: (end_time + 1.hour).iso8601),
      location: event.location,
      status: "confirmed"
    )
  end

  let(:changes) do
    {
      events: [ remote_event ],
      next_sync_token: "new_sync_token"
    }
  end

  before do
    allow(GoogleCalendarService).to receive(:new).with(connection: connection).and_return(calendar_service)
    allow(calendar_service).to receive(:fetch_changes).and_return(changes)
  end

  describe "#perform" do
    it "updates the details of a synchronized event" do
      remote_event.summary = "Rescheduled Software Engineering Exam"
      remote_event.location = "6 MTC"

      expect do
        described_class.perform_now(connection)
      end.not_to change(Event, :count)

      event.reload

      expect(event.event_name).to eq("Rescheduled Software Engineering Exam")
      expect(event.event_time).to eq(start_time + 1.hour)
      expect(event.end_time).to eq(end_time + 1.hour)
      expect(event.location).to eq("6 MTC")
      expect(event.google_calendar_event_id).to eq("google_event_123")
      expect(connection.reload.sync_token).to eq("new_sync_token")
    end

    it "preserves existing events when no changes are returned" do
      changes[:events] = []
      original_attributes = event.attributes

      described_class.perform_now(connection)

      expect(event.reload.attributes).to eq(original_attributes)
      expect(connection.reload.sync_token).to eq("new_sync_token")
    end

    it "does not modify unchanged events or create duplicates" do
      remote_event.start.date_time = start_time.iso8601
      remote_event.end.date_time = end_time.iso8601

      original_attributes = event.reload.attributes

      travel 1.minute do
        expect do
          described_class.perform_now(connection)
          described_class.perform_now(connection)
        end.not_to change(Event, :count)
      end

      expect(event.reload.attributes).to eq(original_attributes)
    end

    it "ignores unrelated events and events belonging to another user" do
      other_user = User.create!(email: "other-student@nyu.edu", password: "password123")
      other_event = Event.create!(user: other_user, event_name: "Another Student Exam", event_time: start_time,
        end_time: end_time, google_calendar_event_id: "other_google_event", notifications_enabled: false)
      original_attributes = event.attributes
      other_attributes = other_event.attributes

      [ "unrelated_google_event", "other_google_event" ].each do |remote_id|
        remote_event.id = remote_id

        expect do
          described_class.perform_now(connection)
        end.not_to change(Event, :count)
      end

      expect(event.reload.attributes).to eq(original_attributes)
      expect(other_event.reload.attributes).to eq(other_attributes)
    end

    it "preserves existing data when retrieving changes fails" do
      allow(calendar_service).to receive(:fetch_changes).and_raise(GoogleCalendarService::Error)

      original_attributes = event.attributes

      expect do
        described_class.perform_now(connection)
      end.to raise_error(GoogleCalendarService::Error)

      expect(event.reload.attributes).to eq(original_attributes)
      expect(connection.reload.sync_token).to eq("existing_sync_token")
    end

    it "preserves existing data when an event update fails" do
      remote_event.end.date_time = start_time.iso8601
      original_attributes = event.attributes

      expect do
        described_class.perform_now(connection)
      end.to raise_error(ActiveRecord::RecordInvalid)

      expect(event.reload.attributes).to eq(original_attributes)
      expect(connection.reload.sync_token).to eq("existing_sync_token")
    end

    it "preserves a missing end time unless the calendar duration changes" do
      event.update!(end_time: nil)
      described_class.perform_now(connection)

      expect(event.reload.event_time).to eq(start_time + 1.hour)
      expect(event.end_time).to be_nil

      remote_event.end.date_time = (start_time + 3.hours).iso8601
      described_class.perform_now(connection)

      expect(event.reload.end_time).to eq(start_time + 3.hours)
    end

    it "reschedules reminders only when a notification-enabled event changes" do
      travel_to(Time.zone.local(2026, 12, 19, 10, 30)) do
        event.update!(notifications_enabled: true)
        clear_enqueued_jobs

        updated_event_time = start_time + 1.hour

        expect do
          described_class.perform_now(connection)
        end.to have_enqueued_job(EventReminderJob).with(event.id, updated_event_time).at(updated_event_time - 24.hours)

        expect(event.reload.event_time).to eq(updated_event_time)
        expect do
          described_class.perform_now(connection)
        end.not_to have_enqueued_job(EventReminderJob)
      end
    end
  end
end
