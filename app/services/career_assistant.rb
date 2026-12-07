class CareerAssistant
  cattr_accessor :client

  def self.build_mind_map(user)
    courses = user.courses.map do |course|
      { course: course.course_code, has_syllabus: user.syllabi.exists?(course: course, status: "completed") }
    end
    response = client.build_mind_map(courses: courses)
    concepts = response[:courses].to_h { |entry| [ entry[:course], entry[:concepts] ] }

    mind_map = user.mind_map || user.build_mind_map
    mind_map.update!(data: {
      courses: courses.map { |course| course.merge(concepts: concepts.fetch(course[:course], [])) },
      links: response[:links]
    })
    mind_map
  end
end
