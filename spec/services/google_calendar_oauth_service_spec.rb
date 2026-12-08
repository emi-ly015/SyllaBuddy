require "rails_helper"
require "uri"
require "net/http"
require "json"

RSpec.describe GoogleCalendarOauthService do
  include ActiveSupport::Testing::TimeHelpers

  let(:service) do
    described_class.new(client_id: "test_client_id", client_secret: "test_client_secret", redirect_uri: "http://localhost:3000/google_calendar/callback")
  end

  describe "#authorization_url" do
    it "generates the correct Google authorization URL" do
      uri = URI.parse(service.authorization_url(state: "test_state"))
      params = URI.decode_www_form(uri.query).to_h

      expect(uri.scheme).to eq("https")
      expect(uri.host).to eq("accounts.google.com")
      expect(uri.path).to eq("/o/oauth2/v2/auth")
      expect(params).to include("client_id" => "test_client_id", "redirect_uri" => "http://localhost:3000/google_calendar/callback",
        "response_type" => "code", "access_type" => "offline", "prompt" => "consent", "state" => "test_state")
      expect(params["scope"].split).to include(GoogleCalendarOauthService::CALENDAR_SCOPE, "openid", "https://www.googleapis.com/auth/userinfo.email")
      expect(uri.to_s).not_to include("test_client_secret")
    end
  end

  describe "#exchange_code" do
    let(:token_response) do
      { access_token: "new_access_token", refresh_token: "new_refresh_token", expires_in: 3600, scope: GoogleCalendarOauthService::CALENDAR_SCOPE }
    end

    let(:account_response) do
      { email: "student@gmail.com", email_verified: true }
    end

    before do
      allow(Net::HTTP).to receive(:post_form).and_return(instance_double(Net::HTTPOK, code: "200", body: token_response.to_json))
      allow(Net::HTTP).to receive(:get_response).and_return(instance_double(Net::HTTPOK, code: "200", body: account_response.to_json))
    end

    it "exchanges the authorization code and returns verified account credentials" do
      expect(Net::HTTP).to receive(:post_form).with(URI("https://oauth2.googleapis.com/token"),
        hash_including("code" => "test_code", "client_id" => "test_client_id", "client_secret" => "test_client_secret",
          "grant_type" => "authorization_code", "redirect_uri" => "http://localhost:3000/google_calendar/callback"))

      expect(Net::HTTP).to receive(:get_response).with(URI("https://openidconnect.googleapis.com/v1/userinfo"), { "Authorization" => "Bearer new_access_token" })

      freeze_time do
        expect(service.exchange_code(code: "test_code")).to eq(google_account_email: "student@gmail.com", access_token: "new_access_token",
          refresh_token: "new_refresh_token", token_expires_at: 1.hour.from_now)
      end
    end

    it "rejects an unsuccessful token exchange" do
      allow(Net::HTTP).to receive(:post_form).and_return(instance_double(Net::HTTPBadRequest, code: "400", body: { error: "invalid_grant" }.to_json))

      expect { service.exchange_code(code: "invalid_code") }.to raise_error(described_class::Error)
    end

    it "rejects credentials without the required calendar permissions" do
      token_response[:scope] = "openid"

      allow(Net::HTTP).to receive(:post_form).and_return(instance_double(Net::HTTPOK, code: "200", body: token_response.to_json))

      expect { service.exchange_code(code: "test_code") }.to raise_error(described_class::Error)
    end

    it "rejects an unverified Google account" do
      account_response[:email_verified] = false

      allow(Net::HTTP).to receive(:get_response).and_return(instance_double(Net::HTTPOK, code: "200", body: account_response.to_json))

      expect { service.exchange_code(code: "test_code") }.to raise_error(described_class::Error)
    end
  end

  describe "#refresh_access_token" do
    let(:user) do
      User.create!(email: "oauth-student@nyu.edu", password: "password123")
    end

    let(:connection) do
      GoogleCalendarConnection.create!(user: user, google_account_email: "student@gmail.com",
        access_token: "existing_access_token", refresh_token: "existing_refresh_token", token_expires_at: 1.hour.from_now)
    end

    it "reuses an access token that has not expired" do
      expect(Net::HTTP).not_to receive(:post_form)
      expect(service.refresh_access_token(connection)).to eq("existing_access_token")
    end

    it "refreshes expired credentials and preserves the refresh token" do
      connection.update!(token_expires_at: 1.hour.ago)

      expect(Net::HTTP).to receive(:post_form).with(URI("https://oauth2.googleapis.com/token"),
        hash_including("refresh_token" => "existing_refresh_token", "grant_type" => "refresh_token")
      ).and_return(instance_double(Net::HTTPOK, code: "200", body: { access_token: "new_access_token", expires_in: 3600 }.to_json))

      freeze_time do
        expect(service.refresh_access_token(connection)).to eq("new_access_token")

        connection.reload

        expect(connection.access_token).to eq("new_access_token")
        expect(connection.refresh_token).to eq("existing_refresh_token")
        expect(connection.token_expires_at).to eq(1.hour.from_now)
      end
    end

    it "preserves existing credentials when refreshing fails" do
      connection.update!(token_expires_at: 1.hour.ago)

      allow(Net::HTTP).to receive(:post_form).and_return(
        instance_double(Net::HTTPBadRequest, code: "400", body: { error: "invalid_grant" }.to_json))

      expect { service.refresh_access_token(connection) }.to raise_error(described_class::Error)

      connection.reload

      expect(connection.access_token).to eq("existing_access_token")
      expect(connection.refresh_token).to eq("existing_refresh_token")
    end
  end
end
