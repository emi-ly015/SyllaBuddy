class FakeGoogleCalendarClient
  attr_reader :events
  attr_accessor :authorization

  def initialize
    @events = []
    @next_id = 1
    @authorization = Signet::OAuth2::Client.new
  end

  def insert_event(calendar_id, google_event)

    if find_event(google_event.id)
        raise Google::Apis::ClientError.new(
            'Event already exists',
            status_code: 409
        )
    end

    event = {
      id: google_event.id,
      summary: google_event.summary,
      start_time: Time.zone.parse(google_event.start.date_time.to_s),
      end_time: Time.zone.parse(google_event.end.date_time.to_s),
      location: google_event.location
    }

      @events << event

      google_event
    end

  def get_event(calendar_id, event_id)
      event = find_event(event_id)

      unless event
          raise Google::Apis::ClientError.new(
              'Event not found',
              status_code: 404
          )
      end

      Google::Apis::CalendarV3::Event.new(id: event[:id])
  end

  def create_event(summary:, start_time:, location:)
    event = { id: "fake_google_event_#{@next_id}", summary: summary,
        start_time: start_time, location: location }
    @events << event
    @next_id += 1
    event
  end

  def find_event(event_id)
    @events.find { |event| event[:id] == event_id }
  end

  def update_event(event_id, changes)
    event = find_event(event_id)
    raise "Google Calendar event not found" unless event
    event.merge!(changes)
    event
  end
end
