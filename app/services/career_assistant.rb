class CareerAssistant
  class Error < StandardError; end

  cattr_accessor :client

  def self.recommend_projects(user, request)
    record_request(user, "project_recommendations") do
      client.recommend_projects(resume: request.resume, skills: request.skills)
    end
  end

  def self.build_mind_map(user)
    courses = course_list(user)
    response = record_request(user, "mind_map") { client.build_mind_map(courses: courses) }

    mind_map = user.mind_map || user.build_mind_map
    mind_map.update!(data: { courses: with_concepts(courses, response[:courses]), links: response[:links] })
    mind_map
  end

  def self.draft_cold_email(user, request)
    record_request(user, "cold_email") do
      client.draft_cold_email(name: request.name, role: request.role, purpose: request.purpose)
    end
  end

  def self.record_request(user, kind)
    result = yield
    user.assistant_requests.create!(kind: kind, status: "answered")
    result
  rescue StandardError
    user.assistant_requests.create!(kind: kind, status: "failed")
    raise Error
  end

  def self.course_list(user)
    courses_with_syllabus = user.syllabi.completed.pluck(:course_id)
    user.courses.map { |course| { course: course.course_code, has_syllabus: courses_with_syllabus.include?(course.id) } }
  end

  def self.with_concepts(courses, found)
    concepts = found.to_h { |entry| [ entry[:course], entry[:concepts] ] }
    courses.map { |course| course.merge(concepts: concepts.fetch(course[:course], [])) }
  end

  private_class_method :record_request, :course_list, :with_concepts
end
