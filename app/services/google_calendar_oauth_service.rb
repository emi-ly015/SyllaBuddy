require "net/http"
require "uri"
require "json"

class GoogleCalendarOauthService
    class Error < StandardError; end

    AUTHORIZATION_URL = "https://accounts.google.com/o/oauth2/v2/auth"
    TOKEN_URL = "https://oauth2.googleapis.com/token"
    USERINFO_URL = "https://openidconnect.googleapis.com/v1/userinfo"
    CALENDAR_SCOPE = "https://www.googleapis.com/auth/calendar.events"
    SCOPES = [
        CALENDAR_SCOPE,
        "openid",
        "https://www.googleapis.com/auth/userinfo.email"
    ].freeze

    def initialize(client_id:, client_secret:, redirect_uri:)
        @client_id = client_id
        @client_secret = client_secret
        @redirect_uri = redirect_uri
    end

    def authorization_url(state:)
        query = URI.encode_www_form(
            client_id: @client_id,
            redirect_uri: @redirect_uri,
            response_type: "code",
            scope: SCOPES.join(" "),
            access_type: "offline",
            prompt: "consent",
            state: state
        )

        "#{AUTHORIZATION_URL}?#{query}"
    end

    def exchange_code(code:)
        credentials = request_tokens(
            "code" => code,
            "grant_type" => "authorization_code",
            "redirect_uri" => @redirect_uri
        )

        if credentials["refresh_token"].blank?
            raise Error, "Google did not provide a refresh token"
        end

        unless credentials["scope"].to_s.split.include?(CALENDAR_SCOPE)
            raise Error, "Google Calendar permissions were not granted"
        end

        account = retrieve_account(credentials["access_token"])

        unless account["email"].present? && account["email_verified"] == true
            raise Error, "Google account email could not be verified"
        end

        token_attributes(credentials).merge(google_account_email: account["email"])
    end

    def refresh_access_token(connection)
        return connection.access_token unless connection.expired?

        credentials = request_tokens(
            "refresh_token" => connection.refresh_token,
            "grant_type" => "refresh_token"
        )

        connection.update!(
            token_attributes(
                credentials,
                existing_refresh_token: connection.refresh_token
            )
        )

        connection.access_token
    end

    private

    def request_tokens(parameters)
        credentials = {
            "client_id" => @client_id,
            "client_secret" => @client_secret
        }

        response = Net::HTTP.post_form(
            URI(TOKEN_URL),
            credentials.merge(parameters)
        )

        data = parse_response(response)
        validate_token_response!(data)

        data
    rescue SocketError, SystemCallError, Timeout::Error,
            OpenSSL::SSL::SSLError
        raise Error, "Unable to communicate with Google"
    end

    def retrieve_account(access_token)
        response = Net::HTTP.get_response(
            URI(USERINFO_URL),
            { "Authorization" => "Bearer #{access_token}" }
        )

        parse_response(response)
    rescue SocketError, SystemCallError, Timeout::Error,
            OpenSSL::SSL::SSLError
        raise Error, "Unable to retrieve Google account information"
    end

    def parse_response(response)
        unless response.code.to_i.between?(200, 299)
            raise Error, "Google authorization request failed"
        end

        data = JSON.parse(response.body)

        unless data.is_a?(Hash)
            raise Error, "Invalid response from Google"
        end

        data
    rescue JSON::ParserError
        raise Error, "Invalid response from Google"
    end

    def validate_token_response!(credentials)
        if credentials["access_token"].blank? ||
                credentials["expires_in"].to_i <= 0
            raise Error, "Invalid Google access credentials"
        end
    end

    def token_attributes(credentials, existing_refresh_token: nil)
        {
            access_token: credentials["access_token"],
            refresh_token: credentials["refresh_token"].presence || existing_refresh_token,
            token_expires_at: Time.current + credentials["expires_in"].to_i.seconds
        }
    end
end
