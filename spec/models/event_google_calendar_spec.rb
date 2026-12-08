require "rails_helper"

RSpec.describe Event, type: :model do
  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let(:event_attributes) do
    { user: user, event_name: "Software Engineering Exam", event_type: "exam",
      event_time: Time.zone.local(2026, 12, 21, 10, 30), location: "2 MTC" }
  end

  describe "Google Calendar synchronization" do
    it "identifies whether an event has been synchronized" do
      event = Event.create!(event_attributes)

      expect(event.google_calendar_event_id).to be_nil
      expect(event.google_calendar_synced?).to be false
      event.update!(google_calendar_event_id: "google_event_123")
      expect(event.reload.google_calendar_event_id).to eq("google_event_123")
      expect(event.google_calendar_synced?).to be true
    end

    it "prevents duplicate Google Calendar event IDs for the same user" do
      attributes = event_attributes.merge(google_calendar_event_id: "google_event_123")

      Event.create!(attributes)

      duplicate = Event.new(attributes)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:google_calendar_event_id]).to be_present

      expect do
        duplicate.save!(validate: false)
      end.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows unsynchronized events and identical IDs belonging to different users" do
      Event.create!(event_attributes)

      expect(Event.new(event_attributes)).to be_valid

      Event.create!(event_attributes.merge(google_calendar_event_id: "google_event_123"))

      other_user = User.create!(email: "other-student@nyu.edu", password: "password123")
      other_event = Event.new(event_attributes.merge(user: other_user, google_calendar_event_id: "google_event_123"))

      expect(other_event).to be_valid
    end
  end
end
