require "rails_helper"

RSpec.describe "CareerAssistant request counting", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }
  let(:request) { ProjectRecommendationRequest.new(skills: "Ruby, SQL") }
  let(:projects) { [ { title: "Budget Tracker", description: "Tracks spending", skills: [ "React" ] } ] }

  after { CareerAssistant.client = nil }

  it "returns the recommended projects and counts one AI message" do
    CareerAssistant.client = double("career assistant client", recommend_projects: projects)

    expect(CareerAssistant.recommend_projects(user, request)).to eq(projects)
    expect(user.assistant_requests.pluck(:kind, :status)).to eq([ [ "project_recommendations", "answered" ] ])
  end

  it "records a failed recommendation request without counting it" do
    client = double("career assistant client")
    allow(client).to receive(:recommend_projects).and_raise(StandardError)
    CareerAssistant.client = client

    expect { CareerAssistant.recommend_projects(user, request) }.to raise_error(CareerAssistant::Error)
    expect(user.assistant_requests.pluck(:kind, :status)).to eq([ [ "project_recommendations", "failed" ] ])
    expect(user.ai_messages_left).to eq(200)
  end

  it "counts one AI message when the mind map is built" do
    CareerAssistant.client = double("career assistant client", build_mind_map: { courses: [], links: [] })

    CareerAssistant.build_mind_map(user)

    expect(user.assistant_requests.pluck(:kind, :status)).to eq([ [ "mind_map", "answered" ] ])
  end
end
