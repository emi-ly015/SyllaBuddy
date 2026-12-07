require "rails_helper"

RSpec.describe "Mind map", type: :request do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:client) do
    double("career assistant client", build_mind_map: { courses: [ { course: "CS-UY 4513", concepts: [ "Agile", "Rails" ] } ], links: [] })
  end

  def student(tier)
    User.create!(first_name: "Test", last_name: "Student", email: "#{tier}@nyu.edu", password: "password123", tier: tier)
  end

  before { CareerAssistant.client = client }
  after { CareerAssistant.client = nil }

  describe "GET /assistant/mind_map" do
    it "asks me to add courses first when my course list is empty" do
      sign_in student("pro")

      get assistant_mind_map_path

      expect(response.body).to include("Add courses to your course list first")
      expect(response.body).not_to include("Build Mind Map")
    end

    it "shows a Build Mind Map button when I have courses but no mind map" do
      user = student("pro")
      Enrollment.create!(user: user, course: course)
      sign_in user

      get assistant_mind_map_path

      expect(response.body).to include("Build Mind Map")
    end

    it "shows my saved mind map with a Regenerate button" do
      user = student("pro")
      Enrollment.create!(user: user, course: course)
      MindMap.create!(user: user, data: { courses: [ { course: "CS-UY 4513", concepts: [ "Agile" ], has_syllabus: false } ], links: [] })
      sign_in user

      get assistant_mind_map_path

      expect(response.body).to include("mind-map-course", "Agile", "Regenerate Mind Map")
      expect(response.body).to include("Upload a syllabus for CS-UY 4513 to see more detailed concepts")
    end

    it "sends a free student back to the assistant page" do
      sign_in student("free")

      get assistant_mind_map_path

      expect(response).to redirect_to(assistant_path)
    end
  end

  describe "POST /assistant/mind_map" do
    it "builds my mind map and shows it" do
      user = student("pro")
      Enrollment.create!(user: user, course: course)
      sign_in user

      expect { post assistant_mind_map_path }.to change(MindMap, :count).by(1)

      expect(response).to redirect_to(assistant_mind_map_path)
      expect(client).to have_received(:build_mind_map)
    end

    it "does not call the assistant when my course list is empty" do
      sign_in student("pro")

      post assistant_mind_map_path

      expect(response).to redirect_to(assistant_mind_map_path)
      expect(client).not_to have_received(:build_mind_map)
    end
  end
end
