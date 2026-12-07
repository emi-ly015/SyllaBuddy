class ExtractSyllabusEventsJob < ApplicationJob
  queue_as :default

  def perform(syllabus)
    GeminiSyllabusExtractor.extract(syllabus).each do |attributes|
      syllabus.events.create!(attributes.merge(user: syllabus.user, course: syllabus.course))
    end
    syllabus.update!(status: "completed")
  rescue StandardError => error
    syllabus.update!(status: "failed", error_message: error.message)
  end
end
