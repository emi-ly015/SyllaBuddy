require "rails_helper"

RSpec.describe "AI message limit for recommendations and the mind map", type: :request do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:client) do
    double("career assistant client",
           recommend_projects: [ { title: "Budget Tracker", description: "Tracks spending", skills: [ "React" ] } ],
           build_mind_map: { courses: [], links: [] })
  end

  def use_all_ai_messages
    200.times { AssistantRequest.create!(user: user, kind: "cold_email", status: "answered") }
  end

  before do
    CareerAssistant.client = client
    Enrollment.create!(user: user, course: course)
    sign_in user
  end

  after { CareerAssistant.client = nil }

  describe "POST /assistant/recommendations" do
    it "counts the request and shows how many AI messages are left" do
      post assistant_recommendations_path, params: { skills: "Ruby" }

      expect(user.ai_messages_left).to eq(199)
      expect(response.body).to include("199 messages left this month")
    end

    it "blocks the request without calling the assistant when I reached the limit" do
      use_all_ai_messages

      post assistant_recommendations_path, params: { skills: "Ruby" }

      expect(response.body).to include("You have reached your monthly AI message limit")
      expect(client).not_to have_received(:recommend_projects)
    end

    it "asks me to try again when the assistant fails" do
      allow(client).to receive(:recommend_projects).and_raise(StandardError)

      post assistant_recommendations_path, params: { skills: "Ruby" }

      expect(response.body).to include("The assistant could not respond. Please try again.")
    end
  end

  describe "POST /assistant/mind_map" do
    it "counts building the mind map as one AI message" do
      post assistant_mind_map_path

      expect(user.ai_messages_left).to eq(199)
    end

    it "blocks building the mind map without calling the assistant when I reached the limit" do
      use_all_ai_messages

      post assistant_mind_map_path
      follow_redirect!

      expect(response.body).to include("You have reached your monthly AI message limit")
      expect(client).not_to have_received(:build_mind_map)
    end

    it "asks me to try again when the assistant fails" do
      allow(client).to receive(:build_mind_map).and_raise(StandardError)

      post assistant_mind_map_path
      follow_redirect!

      expect(response.body).to include("The assistant could not respond. Please try again.")
    end
  end
end
