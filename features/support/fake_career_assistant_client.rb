class FakeCareerAssistantClient
  attr_accessor :projects, :concepts, :links, :email
  attr_reader :calls

  def initialize
    @projects = []
    @concepts = []
    @links = []
    @email = { subject: "", body: "" }
    @calls = 0
  end

  def recommend_projects(resume: nil, skills: nil)
    @calls += 1
    @projects
  end

  def build_mind_map(courses:)
    @calls += 1
    { courses: @concepts, links: @links }
  end

  def draft_cold_email(name:, role:, purpose:)
    @calls += 1
    @email
  end
end
