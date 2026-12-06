require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:password) { "password123" }
  let!(:user) do
    User.create!(first_name: "User", last_name: "1",
                 email: "user1@nyu.edu", password: password)
  end

  def sign_in_with(attempted_password)
    post user_session_path, params: { user: { email: user.email, password: attempted_password } }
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
        sign_in_with(password)

        expect(response).to redirect_to(root_path)
      end
    end

    context "with a wrong password" do
      it "does not sign the user in and shows an error" do
        sign_in_with("wrong-password")

        expect(response).not_to redirect_to(root_path)
        expect(response.body).to include("Invalid")
      end
    end
  end
end
