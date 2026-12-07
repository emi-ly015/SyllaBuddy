class ExtractSyllabusEventsJob < ApplicationJob
  queue_as :default

  def perform(syllabus)
    GeminiSyllabusExtractor.extract(syllabus)
    syllabus.update!(status: "completed")
  rescue StandardError => error
    syllabus.update!(status: "failed", error_message: error.message)
  end
end
