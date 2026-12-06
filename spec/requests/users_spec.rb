require "rails_helper"

RSpec.describe "Users", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }

    describe "GET /users/:id" do
        context "when signed in" do
            before { sign_in alice }

            it "shows the Add Friend button for a stranger" do
                get user_path(bob)

                expect(response.body).to include("Add Friend")
            end

            it "shows Request Pending instead of the button after a request is sent" do
                Friend.create!(user: alice, friend: bob)
                get user_path(bob)

                expect(response.body).to include("Request Pending")
                expect(response.body).not_to include("Add Friend")
            end

            it "hides the button for an active friend" do
                Friend.create!(user: alice, friend: bob, status: "active")
                get user_path(bob)

                expect(response.body).not_to include("Add Friend")
            end

            it "does not show the button on your own profile" do
                get user_path(alice)

                expect(response.body).not_to include("Add Friend")
            end
        end

        context "when signed out" do
            it "redirects to sign in" do
                get user_path(bob)

                expect(response).to redirect_to(new_user_session_path)
            end
        end
    end
end
