require "rails_helper"

RSpec.describe RenewGoogleCalendarChannelsJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let!(:connection) do
    GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com",
      access_token: "fake_access_token", refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now)
  end

  let(:calendar_service) { instance_double(GoogleCalendarService) }

  before do
    allow(GoogleCalendarService).to receive(:new).with(connection: connection).and_return(calendar_service)
    allow(calendar_service).to receive(:register_channel)
  end

  describe "#perform" do
    it "registers notification channels for newly connected accounts" do
      expect(calendar_service).to receive(:register_channel).twice

      expect do
        described_class.perform_now(connection)
      end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)

      expect do
        described_class.perform_now
      end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)
    end

    it "renews expired and soon-to-expire notification channels" do
      expect(calendar_service).to receive(:register_channel).twice

      [ 1.minute.ago, 30.minutes.from_now ].each do |expiration|
        connection.update!(channel_id: "test_channel", resource_id: "test_resource",
          channel_token: "test_token", channel_expires_at: expiration)

        expect do
          described_class.perform_now
        end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)
      end
    end

    it "synchronizes changes without renewing valid notification channels" do
      connection.update!(channel_id: "valid_channel", resource_id: "test_resource",
        channel_token: "test_token", channel_expires_at: 1.day.from_now)

      expect(GoogleCalendarService).not_to receive(:new)

      expect do
        described_class.perform_now
      end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)
    end

    it "continues processing accounts when one registration fails" do
      other_user = User.create!(email: "other-student@nyu.edu", password: "password123")
      other_connection = GoogleCalendarConnection.create!(user: other_user, google_account_email: "other@gmail.com",
        access_token: "other_access_token", refresh_token: "other_refresh_token", token_expires_at: 1.hour.from_now
      )
      other_service = instance_double(GoogleCalendarService)

      allow(calendar_service).to receive(:register_channel).and_raise(GoogleCalendarService::Error)
      allow(GoogleCalendarService).to receive(:new).with(connection: other_connection).and_return(other_service)

      expect(other_service).to receive(:register_channel)

      expect do
        described_class.perform_now
      end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(other_connection)
    end
  end
end
