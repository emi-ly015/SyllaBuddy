require "google/apis/calendar_v3"
require "googleauth"

class GoogleCalendarBaseService
    CALENDAR_ID = "primary".freeze

    CALENDAR_API_ERRORS = [ GoogleCalendarOauthService::Error,
        Google::Apis::Error, Timeout::Error, SocketError,
        SystemCallError, OpenSSL::SSL::SSLError ].freeze

    def initialize(connection:, oauth_service: nil, calendar_client: nil)
        @connection = connection
        @oauth_service = oauth_service || build_oauth_service
        @calendar_client = calendar_client || build_calendar_client
    end

    private

    def build_oauth_service
        # placeholder credentials are permitted exclusively in the test environment
        GoogleCalendarOauthService.new(
            client_id: ENV.fetch("GOOGLE_CLIENT_ID") {
                Rails.env.test? ? "test_client_id" : raise(KeyError, "GOOGLE_CLIENT_ID is missing")
            },
            client_secret: ENV.fetch("GOOGLE_CLIENT_SECRET") {
                Rails.env.test? ? "test_client_secret" : raise(KeyError, "GOOGLE_CLIENT_SECRET is missing")
            },
            redirect_uri: nil
        )
    end

    def build_calendar_client
        Google::Apis::CalendarV3::CalendarService.new.tap do |client|
            client.authorization = Signet::OAuth2::Client.new
        end
    end

    def authorize_calendar_client
        access_token = @oauth_service.refresh_access_token(@connection)
        @calendar_client.authorization.access_token = access_token
    end
end
