require "google/apis/calendar_v3"
require "googleauth"
require "digest"
require "securerandom"
require "uri"

class GoogleCalendarService
  class Error < StandardError; end

  def initialize(connection:, oauth_service: nil, calendar_client: nil, webhook_url: nil)
    @connection = connection
    @oauth_service = oauth_service || GoogleCalendarOauthService.new(client_id: ENV["GOOGLE_CLIENT_ID"],
      client_secret: ENV["GOOGLE_CLIENT_SECRET"], redirect_uri: nil)
    @calendar_client = calendar_client || Google::Apis::CalendarV3::CalendarService.new
    @calendar_client.authorization ||= Signet::OAuth2::Client.new
    @webhook_url = webhook_url || ENV["GOOGLE_CALENDAR_WEBHOOK_URL"]
  end

  def create_event(event)
    authorize_client

    google_event = Google::Apis::CalendarV3::Event.new(id: Digest::SHA256.hexdigest("syllabuddy:#{Rails.env}:#{event.user_id}:#{event.id}"),
      summary: event.event_name, start: event_time(event.event_time), end: event_time(event.end_time || event.event_time + 1.hour), location: event.location)

    remote_event = insert_event(google_event)
    raise Error if remote_event&.id.blank?

    remote_event.id
  rescue StandardError
    raise Error, "Unable to synchronize event with Google Calendar"
  end

  def fetch_changes
    authorize_client
    retrieve_changes(@connection.sync_token)
  rescue StandardError
    raise Error, "Unable to retrieve Google Calendar changes"
  end

  def register_channel
    uri = URI.parse(@webhook_url.to_s)
    raise Error unless uri.is_a?(URI::HTTPS) && uri.host.present?

    authorize_client

    channel = Google::Apis::CalendarV3::Channel.new(id: SecureRandom.uuid, type: "web_hook", address: @webhook_url, token: SecureRandom.hex(32), expiration: 1.day.from_now.to_i * 1000)
    response = @calendar_client.watch_event("primary", channel)

    raise Error unless response&.id == channel.id && response.resource_id.present? && response.expiration.to_f > Time.current.to_f * 1000

    @connection.update!(channel_id: response.id, resource_id: response.resource_id,
      channel_token: channel.token, channel_expires_at: Time.zone.at(response.expiration.to_f / 1000))
  rescue StandardError
    raise Error, "Unable to register Google Calendar notification channel"
  end

  private

  def authorize_client
    @calendar_client.authorization.access_token = @oauth_service.refresh_access_token(@connection)
  end

  def event_time(time)
    Google::Apis::CalendarV3::EventDateTime.new(date_time: time.iso8601)
  end

  def insert_event(event)
    @calendar_client.insert_event("primary", event)
  rescue Google::Apis::ClientError => error
    raise unless error.status_code == 409

    existing_event = @calendar_client.get_event("primary", event.id)
    raise Error unless existing_event&.id == event.id

    existing_event
  end

  def retrieve_changes(sync_token)
    events = []
    options = { show_deleted: true }
    options[:sync_token] = sync_token if sync_token.present?

    loop do
      response = @calendar_client.list_events("primary", **options)
      events.concat(response.items || [])

      if response.next_page_token.blank?
        return { events: events, next_sync_token: response.next_sync_token }
      end

      options[:page_token] = response.next_page_token
    end
  rescue Google::Apis::ClientError => error
    raise unless error.status_code == 410 && sync_token.present?

    retrieve_changes(nil)
  end
end
