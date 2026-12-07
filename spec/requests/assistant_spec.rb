require "rails_helper"

RSpec.describe "Career assistant", type: :request do
  let(:projects) { [ { title: "Personal Budget Tracker", description: "A web app that tracks spending", skills: [ "React", "PostgreSQL" ] } ] }
  let(:client) { double("career assistant client", recommend_projects: projects) }

  def student(tier)
    User.create!(first_name: "Test", last_name: "Student", email: "#{tier}@nyu.edu", password: "password123", tier: tier)
  end

  def ask_for_recommendations(params)
    post assistant_recommendations_path, params: params
  end

  before { CareerAssistant.client = client }
  after { CareerAssistant.client = nil }

  describe "GET /assistant" do
    it "redirects a visitor to the sign-in page" do
      get assistant_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "asks a free student to upgrade instead of showing the form" do
      sign_in student("free")

      get assistant_path

      expect(response.body).to include("Upgrade to Pro")
      expect(response.body).not_to include("Get Recommendations")
    end

    it "shows the form and only my saved projects to a pro student" do
      user = student("pro")
      SavedProject.create!(user: user, title: "Budget Tracker", description: "Tracks spending", skills: "React")
      SavedProject.create!(user: student("free"), title: "Chat App", description: "A chat app", skills: "Ruby")
      sign_in user

      get assistant_path

      expect(response.body).to include("Get Recommendations", "Budget Tracker")
      expect(response.body).not_to include("Chat App")
    end
  end

  describe "POST /assistant/recommendations" do
    context "as a pro student" do
      before { sign_in student("pro") }

      it "shows the recommended projects for my skills" do
        ask_for_recommendations(skills: "Ruby, SQL")

        expect(client).to have_received(:recommend_projects).with(resume: nil, skills: "Ruby, SQL")
        expect(response.body).to include("Personal Budget Tracker", "A web app that tracks spending", "React", "PostgreSQL", "Save Project")
      end

      it "sends my resume to the assistant" do
        ask_for_recommendations(resume: Rack::Test::UploadedFile.new(Rails.root.join("features/fixtures/resume.pdf"), "application/pdf"))

        expect(client).to have_received(:recommend_projects).with(resume: kind_of(ActionDispatch::Http::UploadedFile), skills: nil)
      end

      it "shows an error without calling the assistant when there is no resume or skills" do
        ask_for_recommendations(skills: "")

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Please upload a resume or enter your skills")
        expect(client).not_to have_received(:recommend_projects)
      end

      it "rejects a resume that is not a PDF" do
        ask_for_recommendations(resume: Rack::Test::UploadedFile.new(Rails.root.join("features/fixtures/notes.txt"), "text/plain"))

        expect(response.body).to include("Resume must be a PDF file")
        expect(client).not_to have_received(:recommend_projects)
      end
    end

    it "does not let a free student ask for recommendations" do
      sign_in student("free")

      ask_for_recommendations(skills: "Ruby")

      expect(response).to redirect_to(assistant_path)
      expect(client).not_to have_received(:recommend_projects)
    end
  end

  describe "POST /assistant/saved_projects" do
    let(:project_params) { { saved_project: { title: "Personal Budget Tracker", description: "Tracks spending", skills: "React, PostgreSQL" } } }

    it "saves the project for me and shows it in my saved projects" do
      user = student("pro")
      sign_in user

      expect { post assistant_saved_projects_path, params: project_params }.to change(user.saved_projects, :count).by(1)

      expect(response).to redirect_to(assistant_path)
      follow_redirect!
      expect(response.body).to include("saved-projects", "Personal Budget Tracker")
    end

    it "does not let a free student save projects" do
      sign_in student("free")

      expect { post assistant_saved_projects_path, params: project_params }.not_to change(SavedProject, :count)
    end
  end
end
