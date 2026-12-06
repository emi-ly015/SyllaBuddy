require "rails_helper"

RSpec.describe "Friends", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }

    describe "POST /friends" do
        context "when signed in" do
            before { sign_in alice }

            it "creates a pending request and confirms it" do
                expect {
                    post friends_path, params: { friend_id: bob.id }
                }.to change(Friend, :count).by(1)

                request = Friend.last
                expect(request.user).to eq(alice)
                expect(request.friend).to eq(bob)
                expect(request.status).to eq("pending")
                expect(flash[:notice]).to eq("Friend request sent to User 2.")
            end

            it "rejects a request to yourself" do
                expect {
                    post friends_path, params: { friend_id: alice.id }
                }.not_to change(Friend, :count)

                expect(flash[:alert]).to eq("You cannot send a friend request to yourself.")
            end

            it "rejects a duplicate pending request" do
                Friend.create!(user: alice, friend: bob)

                expect {
                    post friends_path, params: { friend_id: bob.id }
                }.not_to change(Friend, :count)

                expect(flash[:alert]).to eq("Request already pending.")
            end
        end

        context "when signed out" do
            it "redirects to sign in without creating a request" do
                expect {
                    post friends_path, params: { friend_id: bob.id }
                }.not_to change(Friend, :count)

                expect(response).to redirect_to(new_user_session_path)
            end
        end
    end
end