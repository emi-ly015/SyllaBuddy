require "rails_helper"
require "google/apis/calendar_v3"

RSpec.describe GoogleCalendarService do
  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let(:connection) do
    GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com",
      access_token: "fake_access_token", refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now)
  end

  let(:start_time) { Time.zone.local(2026, 12, 21, 10, 30) }
  let(:end_time) { start_time + 2.hours }

  let(:event) do
    double("Event", id: 123, user_id: user.id, event_name: "Software Engineering Exam", event_time: start_time,
      end_time: end_time, location: "2 MTC")
  end

  let(:oauth_service) { instance_double(GoogleCalendarOauthService) }
  let(:authorization) { double("Authorization", access_token: nil) }
  let(:calendar_client) { double("Calendar client", authorization: authorization) }
  let(:remote_event) { Google::Apis::CalendarV3::Event.new(id: "google_event_123") }
  let(:webhook_url) { "https://example.com/google_calendar/webhook" }

  let(:service) do
    described_class.new(connection: connection, oauth_service: oauth_service, calendar_client: calendar_client, webhook_url: webhook_url)
  end

  before do
    allow(oauth_service).to receive(:refresh_access_token).with(connection).and_return("fake_access_token")
    allow(authorization).to receive(:access_token=)
  end

  describe "#create_event" do
    it "creates a Google Calendar event with the correct details" do
      expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
        expect(calendar_id).to eq("primary")
        expect(google_event.summary).to eq(event.event_name)
        expect(google_event.start.date_time.to_time).to eq(start_time.to_time)
        expect(google_event.end.date_time.to_time).to eq(end_time.to_time)
        expect(google_event.location).to eq(event.location)

        remote_event
      end

      expect(service.create_event(event)).to eq("google_event_123")
      expect(authorization).to have_received(:access_token=).with("fake_access_token")
    end

    it "uses a one-hour duration when no end time is provided" do
      allow(event).to receive(:end_time).and_return(nil)

      expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
        expect(google_event.end.date_time.to_time).to eq((start_time + 1.hour).to_time)

        remote_event
      end

      service.create_event(event)
    end

    it "retrieves the existing event instead of creating a duplicate" do
      allow(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
        @event_id = google_event.id

        raise Google::Apis::ClientError.new("Event already exists", status_code: 409)
      end

      expect(calendar_client).to receive(:get_event) do |calendar_id, event_id|
        expect(calendar_id).to eq("primary")
        expect(event_id).to eq(@event_id)

        Google::Apis::CalendarV3::Event.new(id: event_id)
      end

      expect(service.create_event(event)).to eq(@event_id)
    end

    it "raises an error when event creation fails" do
      allow(calendar_client).to receive(:insert_event).and_raise(Google::Apis::ClientError.new("Forbidden", status_code: 403))

      expect { service.create_event(event) }.to raise_error(described_class::Error)
    end
  end

  describe "#fetch_changes" do
    let(:calendar_response) do
      Google::Apis::CalendarV3::Events.new(items: [ remote_event ], next_sync_token: "new_sync_token")
    end

    it "retrieves changes using the existing synchronization token" do
      connection.update!(sync_token: "existing_sync_token")

      expect(calendar_client).to receive(:list_events).with("primary", show_deleted: true, sync_token: "existing_sync_token")
        .and_return(calendar_response)

      expect(service.fetch_changes).to eq(events: [ remote_event ], next_sync_token: "new_sync_token")
      expect(connection.reload.sync_token).to eq("existing_sync_token")
    end

    it "returns an empty collection when no changes are available" do
      allow(calendar_client).to receive(:list_events).and_return(Google::Apis::CalendarV3::Events.new(items: [], next_sync_token: "new_sync_token"))

      expect(service.fetch_changes).to eq(events: [], next_sync_token: "new_sync_token")
    end

    it "retrieves changes across multiple pages" do
      another_event = Google::Apis::CalendarV3::Event.new(id: "google_event_456")

      expect(calendar_client).to receive(:list_events).with("primary", show_deleted: true)
        .ordered.and_return(Google::Apis::CalendarV3::Events.new(items: [ remote_event ], next_page_token: "second_page"))

      expect(calendar_client).to receive(:list_events).with("primary", show_deleted: true, page_token: "second_page")
        .ordered.and_return(Google::Apis::CalendarV3::Events.new(items: [ another_event ], next_sync_token: "new_sync_token"))

      expect(service.fetch_changes).to eq(events: [ remote_event, another_event ], next_sync_token: "new_sync_token")
    end

    it "performs a full synchronization when the sync token expires" do
      connection.update!(sync_token: "expired_sync_token")

      expect(calendar_client).to receive(:list_events).with("primary", show_deleted: true, sync_token: "expired_sync_token")
        .ordered.and_raise(Google::Apis::ClientError.new("Sync token expired", status_code: 410))

      expect(calendar_client).to receive(:list_events).with("primary", show_deleted: true).ordered.and_return(calendar_response)

      expect(service.fetch_changes).to eq(events: [ remote_event ], next_sync_token: "new_sync_token")
    end

    it "raises an error when retrieving changes fails" do
      allow(calendar_client).to receive(:list_events).and_raise(Google::Apis::ClientError.new("Forbidden", status_code: 403))

      expect { service.fetch_changes }.to raise_error(described_class::Error)
    end
  end

  describe "#register_channel" do
    it "registers and stores the notification channel details" do
      expiration = 1.day.from_now.change(usec: 0)
      connection.update!(sync_token: "existing_sync_token")

      expect(calendar_client).to receive(:watch_event) do |calendar_id, channel|
        expect(calendar_id).to eq("primary")
        expect(channel.type).to eq("web_hook")
        expect(channel.address).to eq(webhook_url)
        expect(channel.token).to be_present

        @channel_id = channel.id
        @channel_token = channel.token

        Google::Apis::CalendarV3::Channel.new(id: channel.id, resource_id: "test_resource_id", expiration: expiration.to_i * 1000)
      end

      service.register_channel

      connection.reload

      expect(connection.channel_id).to eq(@channel_id)
      expect(connection.channel_token).to eq(@channel_token)
      expect(connection.resource_id).to eq("test_resource_id")
      expect(connection.channel_expires_at).to eq(expiration)
      expect(connection.sync_token).to eq("existing_sync_token")
    end

    it "raises an error when notification registration fails" do
      allow(calendar_client).to receive(:watch_event).and_raise(Google::Apis::ClientError.new("Forbidden", status_code: 403))

      expect { service.register_channel }.to raise_error(described_class::Error)

      expect(connection.reload.channel_id).to be_nil
    end
  end

  it "does not create an event when authorization fails" do
    allow(oauth_service).to receive(:refresh_access_token).and_raise(GoogleCalendarOauthService::Error)

    expect(calendar_client).not_to receive(:insert_event)

    expect { service.create_event(event) }.to raise_error(described_class::Error)
  end
end
