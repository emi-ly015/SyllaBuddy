require "rails_helper"

RSpec.describe "Personalized Feed", type: :request do
  let(:alice) do
    User.create!(
      first_name: "Alice", last_name: "Smith",
      email: "alice@nyu.edu", password: "password123"
    )
  end

  let(:bob) do
    User.create!(
      first_name: "Bob", last_name: "Jones",
      email: "bob@nyu.edu", password: "password123"
    )
  end

  let(:steven) do
    User.create!(
      first_name: "Steven", last_name: "Li",
      email: "steven@nyu.edu", password: "password123"
    )
  end

  context "when signed in" do
    before { sign_in alice }

    it "displays private posts from friends" do
      Friend.create!(user: alice, friend: bob, status: "active")
      Post.create!(
        user: bob, content: "Software Engineering notes",
        visibility: "private"
      )

      get "/feed"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Software Engineering notes")
    end

    it "hides private posts from non-friends" do
      Post.create!(
        user: steven, content: "Private study notes",
        visibility: "private"
      )

      get "/feed"

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Private study notes")
    end

    it "displays public posts when friends have no posts" do
      Friend.create!(user: alice, friend: bob, status: "active")
      Post.create!(
        user: steven, content: "Study tips for finals",
        visibility: "public"
      )

      get "/feed"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Study tips for finals")
    end

    it "displays the current user's own private posts" do
      Post.create!(
        user: alice, content: "My personal notes",
        visibility: "private"
      )

      get "/feed"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("My personal notes")
    end
  end

  context "when signed out" do
    it "redirects to the sign-in page" do
      get "/feed"

      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
