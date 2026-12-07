class CareerAssistant
  class Error < StandardError; end

  cattr_accessor :client

  def self.build_mind_map(user)
    courses = course_list(user)
    response = client.build_mind_map(courses: courses)

    mind_map = user.mind_map || user.build_mind_map
    mind_map.update!(data: { courses: with_concepts(courses, response[:courses]), links: response[:links] })
    mind_map
  end

  def self.draft_cold_email(user, request)
    begin
      draft = client.draft_cold_email(name: request.name, role: request.role, purpose: request.purpose)
    rescue StandardError
      user.assistant_requests.create!(kind: "cold_email", status: "failed")
      raise Error
    end

    user.assistant_requests.create!(kind: "cold_email", status: "answered")
    draft
  end

  def self.course_list(user)
    courses_with_syllabus = user.syllabi.completed.pluck(:course_id)
    user.courses.map { |course| { course: course.course_code, has_syllabus: courses_with_syllabus.include?(course.id) } }
  end

  def self.with_concepts(courses, found)
    concepts = found.to_h { |entry| [ entry[:course], entry[:concepts] ] }
    courses.map { |course| course.merge(concepts: concepts.fetch(course[:course], [])) }
  end

  private_class_method :course_list, :with_concepts
end
