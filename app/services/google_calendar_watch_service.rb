require 'google/apis/calendar_v3'
require 'googleauth'
require 'securerandom'
require 'uri'

class GoogleCalendarWatchService
    class Error < StandardError; end

    def initialize(connection:, oauth_service: nil, calendar_client: nil, webhook_url: nil)
        @connection = connection
        @oauth_service = oauth_service || build_oauth_service
        @calendar_client = calendar_client || build_calendar_client
        @webhook_url = webhook_url || ENV['GOOGLE_CALENDAR_WEBHOOK_URL']
    end

    def register_channel
        validate_webhook_url!
        authorize_calendar_client

        channel = build_channel

        remote_channel = @calendar_client.watch_event(
            GoogleCalendarService::CALENDAR_ID,
            channel
        )

        validate_channel_response!(channel, remote_channel)

        @connection.update!(
            channel_id: remote_channel.id,
            resource_id: remote_channel.resource_id,
            channel_token: channel.token,
            channel_expires_at: Time.zone.at(
                remote_channel.expiration.to_f / 1000
            )
        )
    rescue *GoogleCalendarService::CALENDAR_API_ERRORS,
            ActiveRecord::RecordInvalid,
            ActiveRecord::RecordNotUnique
        raise Error, 'Unable to register Google Calendar notification channel'
    end

    private

    def build_oauth_service
        GoogleCalendarOauthService.new(
            client_id: ENV.fetch('GOOGLE_CLIENT_ID') {
                Rails.env.test? ? 'test_client_id' : raise(KeyError, 'GOOGLE_CLIENT_ID is missing')
            },
            client_secret: ENV.fetch('GOOGLE_CLIENT_SECRET') {
                Rails.env.test? ? 'test_client_secret' : raise(KeyError, 'GOOGLE_CLIENT_SECRET is missing')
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

    def build_channel
        Google::Apis::CalendarV3::Channel.new(
            id: SecureRandom.uuid,
            type: 'web_hook',
            address: @webhook_url,
            token: SecureRandom.hex(32),
            expiration: 1.day.from_now.to_i * 1000
        )
    end

    def validate_webhook_url!
        uri = URI.parse(@webhook_url.to_s)

        unless uri.is_a?(URI::HTTPS) && uri.host.present?
            raise Error, 'A valid HTTPS webhook URL is required'
        end
    rescue URI::InvalidURIError
        raise Error, 'A valid HTTPS webhook URL is required'
    end

    def validate_channel_response!(channel, remote_channel)
        unless remote_channel &&
            remote_channel.id == channel.id &&
            remote_channel.resource_id.present? &&
            remote_channel.expiration.present? &&
            remote_channel.expiration.to_f > Time.current.to_f * 1000
            raise Error, 'Google Calendar returned invalid channel metadata'
        end
    end
end