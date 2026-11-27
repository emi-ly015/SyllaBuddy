class FakeGeminiClient
  def initialize(events: [], error: nil)
    @events = events
    @error = error
  end

  def extract_events(_pdf)
    raise StandardError, @error if @error

    @events
  end
end
