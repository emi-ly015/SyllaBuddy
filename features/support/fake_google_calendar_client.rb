class FakeGoogleCalendarClient
  attr_reader :events

  def initialize
    @events = []
    @next_id = 1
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
