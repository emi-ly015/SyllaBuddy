class ReviewChatbot
  class Error < StandardError; end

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
    question = add_message("student", content)

    begin
      response = self.class.client.respond(history: @syllabus.chat_messages.to_a, events: @syllabus.events.to_a)

      ActiveRecord::Base.transaction do
        response[:actions].each { |action| apply(action) }
        question.update!(status: "answered")
        add_message("chatbot", response[:reply])
      end
    rescue StandardError
      question.update!(status: "failed")
      raise Error
    end
  end

  private

  def add_message(sender, content)
    @syllabus.chat_messages.create!(user: @syllabus.user, sender: sender, content: content)
  end

  def apply(action)
    changes = action.except(:action, :event_name)

    case action[:action]
    when "confirm_all" then @syllabus.events.update_all(confirmed: true)
    when "update" then find_event(action)&.update!(changes)
    when "delete" then find_event(action)&.then { |event| @syllabus.events.destroy(event) }
    when "add" then @syllabus.events.create!(changes.merge(event_name: action[:event_name], user: @syllabus.user, course: @syllabus.course))
    end
  end

  def find_event(action)
    @syllabus.events.find_by(event_name: action[:event_name])
  end
end
