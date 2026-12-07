class ExtractSyllabusEventsJob < ApplicationJob
  queue_as :default

  def perform(syllabus)
    save_events(syllabus, GeminiSyllabusExtractor.extract(syllabus))
    syllabus.update!(status: "completed")
  rescue StandardError => error
    syllabus.update!(status: "failed", error_message: error.message)
  end

  private

  def save_events(syllabus, events)
    events.each do |attributes|
      syllabus.events.create!(attributes.merge(user: syllabus.user, course: syllabus.course))
    end
  end
end
