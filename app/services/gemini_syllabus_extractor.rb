class GeminiSyllabusExtractor
  cattr_accessor :client

  def self.extract(syllabus)
    client.extract_events(syllabus.file.download)
  end
end
