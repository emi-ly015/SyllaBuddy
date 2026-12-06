require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let!(:user) do
    User.create!(first_name: "User", last_name: "1",
                 email: "user1@nyu.edu", password: "password123")
  end

  describe "GET /users/sign_in" do
    it "renders the sign-in page" do
      get new_user_session_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Email", "Password", "Log in")
    end
  end

  describe "POST /users/sign_in" do
    context "with valid credentials" do
      it "signs the user in and redirects to the homepage" do
        post user_session_path, params: { user: { email: user.email, password: "password123" } }

        expect(response).to redirect_to(root_path)
      end
    end

    context "with a wrong password" do
      it "does not sign the user in and shows an error" do
        post user_session_path, params: { user: { email: user.email, password: "wrong-password" } }

        expect(response).not_to redirect_to(root_path)
        expect(response.body).to include("Invalid")
      end
    end
  end
end