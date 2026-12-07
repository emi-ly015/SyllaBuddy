require "rails_helper"

RSpec.describe "Posts", type: :request do
  let(:alice) do
    User.create!(
      first_name: "Alice",
      last_name: "Smith",
      email: "alice@nyu.edu",
      password: "password123"
    )
  end

  context "when signed in" do
    before { sign_in alice }

    it "displays the post creation form" do
      get new_post_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Content", "Visibility")
    end

    it "publishes a valid post" do
      expect {
        post posts_path, params: {
          post: {
            content: "Does anyone have CS4513 notes?",
            visibility: "private"
          }
        }
      }.to change(Post, :count).by(1)

      expect(Post.last.user).to eq(alice)
      expect(flash[:notice]).to eq("Post published successfully")
    end

    it "rejects an empty post" do
      expect {
        post posts_path, params: {
          post: {
            content: "",
            visibility: "public"
          }
        }
      }.not_to change(Post, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Post cannot be empty")
    end
  end

  context "when signed out" do
    it "prevents unauthorized post creation" do
      expect {
        post posts_path, params: {
          post: {
            content: "Study notes",
            visibility: "public"
          }
        }
      }.not_to change(Post, :count)

      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
