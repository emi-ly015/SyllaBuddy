require 'google/apis/calendar_v3'
require 'googleauth'
require 'digest'

class GoogleCalendarService
    class Error < StandardError; end

    CALENDAR_ID = 'primary'.freeze
    # syllabus events may not specify an end time
    # this uses a one-hour duration for google calendar without modifying the local event
    DEFAULT_EVENT_DURATION = 1.hour

    def initialize(connection:, oauth_service: nil, calendar_client: nil)
        @connection = connection
        @oauth_service = oauth_service || build_oauth_service
        @calendar_client = calendar_client || build_calendar_client
    end

    def create_event(event)
        validate_event_times!(event)
        authorize_calendar_client

        google_event = build_google_event(event)
        remote_event = insert_or_retrieve_event(google_event)

        if remote_event&.id.blank?
            raise Error, 'Google Calendar did not return an event ID'
        end

        remote_event.id
    rescue GoogleCalendarOauthService::Error,
            Google::Apis::Error,
            Timeout::Error,
            SocketError,
            SystemCallError,
            OpenSSL::SSL::SSLError
        raise Error, 'Unable to synchronize event with Google Calendar'
    end

    def fetch_changes
        authorize_calendar_client
        retrieve_changes(@connection.sync_token)
    rescue GoogleCalendarOauthService::Error,
            Google::Apis::Error,
            Timeout::Error,
            SocketError,
            SystemCallError,
            OpenSSL::SSL::SSLError
        raise Error, 'Unable to retrieve Google Calendar changes'
    end

    private
    def build_oauth_service
        # without configured credentials, the outbound cucumber scenarios could encounter a KeyError before reaching the simulated google cal api
        # this allows placeholder credentials exclusively in the test environment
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
        # tap returns the original object after executing the block allowing me to initialize and configure the client without explicitly returning it
        Google::Apis::CalendarV3::CalendarService.new.tap do |client|
            client.authorization = Signet::OAuth2::Client.new
        end
    end

    def authorize_calendar_client
        access_token = @oauth_service.refresh_access_token(@connection)
        @calendar_client.authorization.access_token = access_token
    end

    def retrieve_changes(sync_token)
        events = []
        options = { show_deleted: true }

        if sync_token.present?
            options[:sync_token] = sync_token
        end

        loop do
            response = @calendar_client.list_events(CALENDAR_ID, **options)
            events.concat(response.items || [])

            if response.next_page_token.blank?
                return {events: events, next_sync_token: response.next_sync_token}
            end

            options[:page_token] = response.next_page_token
        end
        rescue Google::Apis::ClientError => error
            raise unless error.status_code == 410 && sync_token.present?

        retrieve_changes(nil)
    end

    def google_event_identifier(event)
        # generating a deterministic identifier means that retrying synchronization for the same local event produces the same remote identifier
        # SHA-256 will produce a 64-character hexadecimal string compatible with Google's event identifier character restrictions
        Digest::SHA256.hexdigest("syllabuddy:#{Rails.env}:#{event.user_id}:#{event.id}")
    end

    def build_google_event(event)
        end_time = event.end_time || event.event_time + DEFAULT_EVENT_DURATION

        Google::Apis::CalendarV3::Event.new(
            id: google_event_identifier(event),
            summary: event.event_name,
            start: Google::Apis::CalendarV3::EventDateTime.new(date_time: event.event_time.iso8601),
            end: Google::Apis::CalendarV3::EventDateTime.new(date_time: end_time.iso8601),
            location: event.location
        )
    end

    def validate_event_times!(event)
        if event.event_time.blank?
            raise Error, 'Event start time is required'
        end

        if event.end_time.present? && event.end_time <= event.event_time
            raise Error, 'Event end time must be after its start time'
        end
    end

    def insert_or_retrieve_event(google_event)
        @calendar_client.insert_event(CALENDAR_ID, google_event)
    rescue Google::Apis::ClientError => error
        raise unless error.status_code == 409

        existing_event = @calendar_client.get_event(CALENDAR_ID, google_event.id)

        unless existing_event&.id == google_event.id
            raise Error, 'Unable to verify existing Google Calendar event'
        end

        existing_event
    end
end
