class ExtractSyllabusEventsJob < ApplicationJob
  queue_as :default

  def perform(syllabus)
    events = GeminiSyllabusExtractor.extract(syllabus)
    ActiveRecord::Base.transaction do
      save_events(syllabus, events)
      syllabus.update!(status: "completed")
    end
  rescue StandardError => error
    syllabus.events.reset
    syllabus.update!(status: "failed", error_message: error.message)
  end

  private

  def save_events(syllabus, events)
    events.each do |attributes|
      syllabus.events.create!(attributes.merge(user: syllabus.user, course: syllabus.course))
    end
  end
end
