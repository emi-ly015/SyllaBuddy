require "rails_helper"

RSpec.describe "Peer Connections", type: :request do
  let(:alice) do
    User.create!(
      first_name: "Alice", last_name: "Smith",
      email: "alice@nyu.edu", password: "password123"
    )
  end

  let(:steven) do
    User.create!(
      first_name: "Steven", last_name: "Li",
      email: "steven@nyu.edu", password: "password123"
    )
  end

  let(:charlotte) do
    User.create!(
      first_name: "Charlotte", last_name: "Shi",
      email: "charlotte@nyu.edu", password: "password123"
    )
  end

  let(:course) do
    Course.create!(
      course_code: "CS4513",
      course_name: "Software Engineering"
    )
  end

  context "when signed in" do
    before { sign_in alice }

    it "displays current and former course peers" do
      Enrollment.create!(user: steven, course: course, status: "current")
      Enrollment.create!(user: charlotte, course: course, status: "completed")

      get "/peer_connections", params: { search: "CS4513" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Steven Li", "Charlotte Shi")
    end

    it "displays a message and creation link for a missing course" do
      get "/peer_connections", params: { search: "CS9999" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Course not found")
      expect(response.body).to include("Create New Course", new_course_path)
    end

    it "displays a message when no other peers are found" do
      Enrollment.create!(user: alice, course: course, status: "current")

      get "/peer_connections", params: { search: "CS4513" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("No peers found")
    end

    it "displays friendship status for existing friends" do
      Enrollment.create!(user: steven, course: course, status: "current")
      Friend.create!(user: alice, friend: steven, status: "active")

      get "/peer_connections", params: { search: "CS4513" }

      result = Nokogiri::HTML(response.body).at_css("#peer_#{steven.id}")

      expect(result.text).to include("Friends")
      expect(result.text).not_to include("Add Friend")
    end

    it "displays an add friend option for unconnected peers" do
      Enrollment.create!(user: steven, course: course, status: "current")

      get "/peer_connections", params: { search: "CS4513" }

      result = Nokogiri::HTML(response.body).at_css("#peer_#{steven.id}")

      expect(result.text).to include("Add Friend")
    end
  end

  context "when signed out" do
    it "redirects to the sign-in page" do
      get "/peer_connections"

      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
