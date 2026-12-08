class FakeGoogleCalendarClient
  attr_reader :events
  attr_accessor :authorization

  def initialize
    @events = []
    @authorization = Signet::OAuth2::Client.new
  end

  def insert_event(_calendar_id, google_event)
    @events << { id: google_event.id, summary: google_event.summary,
      start_time: Time.zone.parse(google_event.start.date_time.to_s),
      end_time: Time.zone.parse(google_event.end.date_time.to_s),
      location: google_event.location }
    google_event
  end

  def list_events(_calendar_id, **_options)
    google_events = @events.map do |event|
      Google::Apis::CalendarV3::Event.new(id: event[:id], summary: event[:summary],
        start: Google::Apis::CalendarV3::EventDateTime.new(date_time: event[:start_time].iso8601),
        end: Google::Apis::CalendarV3::EventDateTime.new(date_time: event[:end_time].iso8601),
        location: event[:location],
        status: "confirmed"
      )
    end

    Google::Apis::CalendarV3::Events.new(items: google_events, next_sync_token: "fake_sync_token")
  end

  def create_event(summary:, start_time:, location:, end_time: nil)
    event = { id: "fake_google_event_#{@events.size + 1}", summary: summary,
      start_time: start_time, end_time: end_time || start_time + 1.hour, location: location
    }

    @events << event
    event
  end

  def update_event(event_id, changes)
    event = @events.find { |item| item[:id] == event_id }

    if changes.key?(:start_time) && !changes.key?(:end_time)
      duration = event[:end_time] - event[:start_time]
      changes[:end_time] = changes[:start_time] + duration
    end

    event.merge!(changes)
  end
end
