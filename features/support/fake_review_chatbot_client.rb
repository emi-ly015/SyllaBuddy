class FakeReviewChatbotClient
  attr_reader :calls

  def initialize(reply: "OK", actions: [], error: nil)
    @reply = reply
    @actions = actions
    @error = error
    @calls = 0
  end

  def respond(history:, events:)
    @calls += 1
    raise StandardError, @error if @error

    { reply: @reply, actions: @actions }
  end
end
