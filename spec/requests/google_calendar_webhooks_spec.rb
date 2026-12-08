require "rails_helper"

RSpec.describe "Google Calendar webhooks", type: :request do
  include ActiveJob::TestHelper

  let(:user) do
    User.create!(email: "calendar-student@nyu.edu", password: "password123")
  end

  let!(:connection) do
    GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com", access_token: "fake_access_token",
      refresh_token: "fake_refresh_token", token_expires_at: 1.hour.from_now, channel_id: "test_channel_id",
      resource_id: "test_resource_id", channel_token: "test_channel_token", channel_expires_at: 1.day.from_now)
  end

  let(:headers) do
    { "X-Goog-Channel-ID" => connection.channel_id, "X-Goog-Resource-ID" => connection.resource_id,
      "X-Goog-Channel-Token" => connection.channel_token, "X-Goog-Resource-State" => "exists" }
  end

  describe "POST /google_calendar/webhook" do
    it "accepts valid notifications and schedules synchronization" do
      expect do
        post "/google_calendar/webhook", headers: headers
      end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)

      expect(response).to have_http_status(:ok)
    end

    it "rejects notifications with invalid channel credentials" do
      invalid_headers = [ headers.merge("X-Goog-Channel-ID" => "unknown_channel"), headers.merge("X-Goog-Resource-ID" => "incorrect_resource"),
        headers.merge("X-Goog-Channel-Token" => "incorrect_token"), headers.except("X-Goog-Channel-Token") ]

      invalid_headers.each do |notification|
        expect do
          post "/google_calendar/webhook", headers: notification
        end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

        expect(response).to have_http_status(:forbidden)
      end
    end

    it "rejects notifications from expired channels" do
      connection.update!(channel_expires_at: 1.minute.ago)

      expect do
        post "/google_calendar/webhook", headers: headers
      end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

      expect(response).to have_http_status(:forbidden)
    end

    it "acknowledges notifications that do not require synchronization" do
      [ "sync", "unsupported" ].each do |state|
        expect do
          post "/google_calendar/webhook", headers: headers.merge("X-Goog-Resource-State" => state)
        end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
