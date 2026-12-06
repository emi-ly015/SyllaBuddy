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

    let(:carol) { User.create!(first_name: "User", last_name: "3", email: "user3@nyu.edu", password: "password123") }

    describe "GET /friends" do
        before { sign_in alice }

        it "lists active friends and incoming requests separately" do
            Friend.create!(user: bob, friend: alice, status: "active")
            Friend.create!(user: carol, friend: alice)

            get friends_path

            expect(response).to have_http_status(:ok)
            expect(response.body).to include("friends_list", "incoming_requests_list")
            expect(response.body).to include("User 2", "User 3")
        end

        it "redirects to sign in when signed out" do
            sign_out alice
            get friends_path

            expect(response).to redirect_to(new_user_session_path)
        end
    end

    describe "PATCH /friends/:id" do
        context "as the recipient" do
            before { sign_in alice }

            it "activates a pending request" do
                friendship = Friend.create!(user: bob, friend: alice)

                patch friend_path(friendship)

                expect(friendship.reload.status).to eq("active")
                expect(response).to redirect_to(friends_path)
            end
        end

        context "as someone other than the recipient" do
            it "refuses and leaves the request pending" do
                friendship = Friend.create!(user: bob, friend: carol)
                sign_in alice

                patch friend_path(friendship)

                expect(friendship.reload.status).to eq("pending")
                expect(flash[:alert]).to eq("You are not allowed to respond to this request.")
            end
        end

        context "when the request no longer exists" do
            it "shows that it is unavailable" do
                sign_in alice

                patch friend_path(id: 0)

                expect(flash[:alert]).to eq("This request is no longer available.")
            end
        end
    end

    describe "DELETE /friends/:id (id is the other student's id)" do
        context "when signed in" do
            before { sign_in alice }

            it "removes an active friendship I received" do
                Friend.create!(user: bob, friend: alice, status: "active")

                expect { delete friend_path(bob) }.to change(Friend, :count).by(-1)

                expect(response).to redirect_to(friends_path)
                expect(flash[:notice]).to eq("You are no longer friends with User 2.")
            end

            it "removes an active friendship I sent" do
                Friend.create!(user: alice, friend: bob, status: "active")

                expect { delete friend_path(bob) }.to change(Friend, :count).by(-1)
            end

            it "declines a pending request sent to me" do
                Friend.create!(user: bob, friend: alice)

                expect { delete friend_path(bob) }.to change(Friend, :count).by(-1)
            end

            it "cancels a pending request I sent" do
                Friend.create!(user: alice, friend: bob)

                expect { delete friend_path(bob) }.to change(Friend, :count).by(-1)
            end

            it "refuses when there is no relationship" do
                expect { delete friend_path(carol) }.not_to change(Friend, :count)

                expect(flash[:alert]).to eq("You are not friends with User 3.")
            end

            it "never touches other students' friendships" do
                Friend.create!(user: bob, friend: carol, status: "active")

                expect { delete friend_path(bob) }.not_to change(Friend, :count)

                expect(flash[:alert]).to eq("You are not friends with User 2.")
            end
        end

        context "when signed out" do
            it "redirects to sign in and keeps the friendship" do
                Friend.create!(user: bob, friend: carol, status: "active")

                expect { delete friend_path(bob) }.not_to change(Friend, :count)

                expect(response).to redirect_to(new_user_session_path)
            end
        end
    end

end