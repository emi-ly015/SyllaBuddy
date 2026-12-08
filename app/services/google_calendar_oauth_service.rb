require "net/http"
require "uri"
require "json"

class GoogleCalendarOauthService
  class Error < StandardError; end

  CALENDAR_SCOPE = "https://www.googleapis.com/auth/calendar.events"

  def initialize(client_id:, client_secret:, redirect_uri:)
    @client_id = client_id
    @client_secret = client_secret
    @redirect_uri = redirect_uri
  end

  def authorization_url(state:)
    query = URI.encode_www_form(client_id: @client_id, redirect_uri: @redirect_uri,
      response_type: "code", scope: "#{CALENDAR_SCOPE} openid https://www.googleapis.com/auth/userinfo.email",
      access_type: "offline", prompt: "consent", state: state)

    "https://accounts.google.com/o/oauth2/v2/auth?#{query}"
  end

  def exchange_code(code:)
    credentials = request_tokens("code" => code, "grant_type" => "authorization_code", "redirect_uri" => @redirect_uri)

    if credentials["refresh_token"].blank?
      raise Error, "Google did not provide a refresh token"
    end

    unless credentials["scope"].to_s.split.include?(CALENDAR_SCOPE)
      raise Error, "Google Calendar permissions were not granted"
    end

    response = Net::HTTP.get_response(URI("https://openidconnect.googleapis.com/v1/userinfo"),
      { "Authorization" => "Bearer #{credentials['access_token']}" })

    account = parse_response(response)

    unless account["email"].present? && account["email_verified"] == true
      raise Error, "Google account email could not be verified"
    end

    token_attributes(credentials).merge(google_account_email: account["email"])
  rescue SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError
    raise Error, "Unable to communicate with Google"
  end

  def refresh_access_token(connection)
    return connection.access_token unless connection.expired?

    credentials = request_tokens("refresh_token" => connection.refresh_token, "grant_type" => "refresh_token")

    connection.update!(token_attributes(credentials, existing_refresh_token: connection.refresh_token))
    connection.access_token
  rescue SocketError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError
    raise Error, "Unable to communicate with Google"
  end

  private

  def request_tokens(parameters)
    response = Net::HTTP.post_form(URI("https://oauth2.googleapis.com/token"),
      { "client_id" => @client_id, "client_secret" => @client_secret }.merge(parameters))

    credentials = parse_response(response)

    if credentials["access_token"].blank? || credentials["expires_in"].to_i <= 0
      raise Error, "Invalid Google access credentials"
    end

    credentials
  end

  def parse_response(response)
    unless response.code.to_i.between?(200, 299)
      raise Error, "Google authorization request failed"
    end

    data = JSON.parse(response.body)
    raise Error, "Invalid response from Google" unless data.is_a?(Hash)

    data
  rescue JSON::ParserError
    raise Error, "Invalid response from Google"
  end

  def token_attributes(credentials, existing_refresh_token: nil)
    {
      access_token: credentials["access_token"],
      refresh_token: credentials["refresh_token"].presence || existing_refresh_token,
      token_expires_at: Time.current + credentials["expires_in"].to_i.seconds
    }
  end
end
