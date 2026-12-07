class ReviewChatbot
  cattr_accessor :client

  def self.greeting_for(syllabus)
    if syllabus.events.any?
      "Are these events correct?"
    else
      "There are no events to review for this syllabus."
    end
  end

  def initialize(syllabus)
    @syllabus = syllabus
  end

  def reply_to(content)
    @syllabus.chat_messages.create!(user: @syllabus.user, sender: "student", content: content)

    response = self.class.client.respond(history: @syllabus.chat_messages.to_a, events: @syllabus.events.to_a)

    response[:actions].each do |action|
      if action[:action] == "confirm_all"
        @syllabus.events.update_all(confirmed: true)
      elsif action[:action] == "update"
        event = @syllabus.events.find_by(event_name: action[:event_name])
        event&.update!(action.except(:action, :event_name))
      elsif action[:action] == "delete"
        event = @syllabus.events.find_by(event_name: action[:event_name])
        @syllabus.events.destroy(event) if event
      elsif action[:action] == "add"
        @syllabus.events.create!(action.except(:action).merge(user: @syllabus.user, course: @syllabus.course))
      end
    end

    @syllabus.chat_messages.create!(user: @syllabus.user, sender: "chatbot", content: response[:reply])
  end
end
