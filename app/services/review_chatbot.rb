class ReviewChatbot
  cattr_accessor :client

  def self.greeting_for(syllabus)
    if syllabus.events.any?
      "Are these events correct?"
    else
      "There are no events to review for this syllabus."
    end
  end
end
