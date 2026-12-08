require "rails_helper"
require "uri"

RSpec.describe "Google Calendar connections", type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  let(:user) do
    User.create!(email: "student@nyu.edu", password: "password123")
  end

  let(:credentials) do
    { google_account_email: "student@gmail.com", access_token: "test_access_token",
      refresh_token: "test_refresh_token", token_expires_at: 1.hour.from_now }
  end

  let(:oauth_service) { instance_double(GoogleCalendarOauthService) }

  def initiate_authorization
    post google_calendar_connection_path
    URI.decode_www_form(URI.parse(response.location).query).to_h.fetch("state")
  end

  it "requires authentication for Google Calendar connections" do
    get new_google_calendar_connection_path
    expect(response).to redirect_to(new_user_session_path)

    get google_calendar_connection_path
    expect(response).to redirect_to(new_user_session_path)

    post google_calendar_connection_path
    expect(response).to redirect_to(new_user_session_path)

    get google_calendar_callback_path
    expect(response).to redirect_to(new_user_session_path)
  end

  context "when the user is signed in" do
    before do
      sign_in user

      allow(GoogleCalendarOauthService).to receive(:new).and_return(oauth_service)

      allow(oauth_service).to receive(:authorization_url) do |state:|
        "https://accounts.google.com/o/oauth2/v2/auth?#{URI.encode_www_form(state: state)}"
      end

      allow(oauth_service).to receive(:exchange_code).with(code: "test_code").and_return(credentials)
    end

    it "displays the connection page when Google Calendar is not connected" do
      get google_calendar_connection_path
      expect(response).to redirect_to(new_google_calendar_connection_path)

      get new_google_calendar_connection_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Connect Google Calendar")
    end

    it "displays the connected account without exposing credentials" do
      user.create_google_calendar_connection!(credentials)

      get google_calendar_connection_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("student@gmail.com")
      expect(response.body).not_to include("test_access_token")
      expect(response.body).not_to include("test_refresh_token")
    end

    it "redirects to Google with a new OAuth state for each authorization attempt" do
      first_state = initiate_authorization

      expect(response).to have_http_status(:redirect)
      expect(URI.parse(response.location).host).to eq("accounts.google.com")
      expect(first_state).to be_present

      second_state = initiate_authorization

      expect(second_state).to be_present
      expect(second_state).not_to eq(first_state)
    end

    it "creates a connection and schedules notification registration" do
      state = initiate_authorization

      expect do
        get google_calendar_callback_path, params: { code: "test_code", state: state }
      end.to change(GoogleCalendarConnection, :count).by(1).and change(User, :count).by(0)

      connection = user.reload.google_calendar_connection

      expect(connection.google_account_email).to eq("student@gmail.com")
      expect(connection.access_token).to eq("test_access_token")
      expect(connection.refresh_token).to eq("test_refresh_token")
      expect(RenewGoogleCalendarChannelsJob).to have_been_enqueued.with(connection)
      expect(response).to redirect_to(google_calendar_connection_path)
      expect(flash[:notice]).to eq("Google Calendar connected successfully.")
    end

    it "does not create a connection when authorization is denied" do
      state = initiate_authorization

      expect(oauth_service).not_to receive(:exchange_code)

      expect do
        get google_calendar_callback_path, params: { error: "access_denied", state: state }
      end.not_to have_enqueued_job(RenewGoogleCalendarChannelsJob)

      expect(user.reload.google_calendar_connection).to be_nil
      expect(response).to redirect_to(new_google_calendar_connection_path)
      expect(flash[:alert]).to eq("Permission to access Google Calendar was denied.")
    end

    it "prevents duplicate Google Calendar connections" do
      connection = user.create_google_calendar_connection!(credentials)

      expect(oauth_service).not_to receive(:authorization_url)

      expect do
        post google_calendar_connection_path
      end.not_to change(GoogleCalendarConnection, :count)

      expect(user.reload.google_calendar_connection).to eq(connection)
      expect(response).to redirect_to(google_calendar_connection_path)
    end

    it "rejects invalid, reused, and other users' OAuth states" do
      expect(oauth_service).not_to receive(:exchange_code)

      state = initiate_authorization

      get google_calendar_callback_path, params: { code: "test_code", state: "incorrect_state" }

      expect(response).to redirect_to(new_google_calendar_connection_path)
      expect(user.reload.google_calendar_connection).to be_nil

      get google_calendar_callback_path, params: { code: "test_code", state: state }

      expect(response).to redirect_to(new_google_calendar_connection_path)
      expect(user.reload.google_calendar_connection).to be_nil

      state = initiate_authorization
      other_user = User.create!(email: "other-student@nyu.edu", password: "password123")

      sign_out user
      sign_in other_user
      get google_calendar_callback_path, params: { code: "test_code", state: state }

      expect(response).to redirect_to(new_google_calendar_connection_path)
      expect(other_user.reload.google_calendar_connection).to be_nil
    end

    it "does not create a connection when the token exchange fails" do
      state = initiate_authorization

      allow(oauth_service).to receive(:exchange_code).and_raise(GoogleCalendarOauthService::Error)

      expect do
        get google_calendar_callback_path, params: { code: "test_code", state: state }
      end.not_to change(GoogleCalendarConnection, :count)

      expect(response).to redirect_to(new_google_calendar_connection_path)
      expect(flash[:alert]).to eq("Unable to connect Google Calendar. Please try again.")
    end
  end
end
