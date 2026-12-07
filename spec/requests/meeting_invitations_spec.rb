require "rails_helper"

RSpec.describe "MeetingInvitations", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:carol) { User.create!(first_name: "User", last_name: "3", email: "user3@nyu.edu", password: "password123") }
    let(:start_at) { Time.zone.local(2026, 12, 1, 10) }
    let(:event) do
        Event.create!(user: alice, event_name: "Study Group", event_type: "personal",
                      start_time: start_at, end_time: start_at + 1.hour)
    end

    context "when signed in as the event owner" do
        before { sign_in alice }

        describe "GET /meeting_invitations/new" do
            it "lists my friends to invite" do
                Friend.create!(user: alice, friend: bob, status: "active")

                get new_meeting_invitation_path(event_id: event.id)

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("User 2", "Send Invitation")
            end
        end

        describe "POST /meeting_invitations" do
            it "invites a friend" do
                Friend.create!(user: alice, friend: bob, status: "active")

                expect {
                    post meeting_invitations_path, params: { event_id: event.id, recipient_id: bob.id }
                }.to change(MeetingInvitation, :count).by(1)

                expect(response).to redirect_to(event_path(event))
                expect(flash[:notice]).to eq("Meeting invitation sent to User 2.")
            end

            it "refuses someone who is not a friend" do
                expect {
                    post meeting_invitations_path, params: { event_id: event.id, recipient_id: carol.id }
                }.not_to change(MeetingInvitation, :count)

                expect(flash[:alert]).to eq("You can only invite friends.")
            end

            it "refuses a duplicate invitation" do
                Friend.create!(user: alice, friend: bob, status: "active")
                MeetingInvitation.create!(event: event, sender: alice, recipient: bob)

                expect {
                    post meeting_invitations_path, params: { event_id: event.id, recipient_id: bob.id }
                }.not_to change(MeetingInvitation, :count)

                expect(flash[:alert]).to eq("Invitation already sent.")
            end

            it "refuses an unknown recipient" do
                expect {
                    post meeting_invitations_path, params: { event_id: event.id, recipient_id: 0 }
                }.not_to change(MeetingInvitation, :count)

                expect(flash[:alert]).to eq("You can only invite friends.")
            end
        end
    end

    context "when signed in as someone who does not own the event" do
        it "refuses to invite anyone" do
            Friend.create!(user: bob, friend: carol, status: "active")
            sign_in bob

            expect {
                post meeting_invitations_path, params: { event_id: event.id, recipient_id: carol.id }
            }.not_to change(MeetingInvitation, :count)

            expect(flash[:alert]).to eq("You are not allowed to change this event.")
        end
    end

    context "when signed out" do
        it "redirects to sign in" do
            post meeting_invitations_path, params: { event_id: event.id, recipient_id: bob.id }

            expect(response).to redirect_to(new_user_session_path)
        end
    end

    context "when signed in as the invited student" do
        let!(:invitation) do
            Friend.create!(user: alice, friend: bob, status: "active")
            MeetingInvitation.create!(event: event, sender: alice, recipient: bob)
        end

        before { sign_in bob }

        describe "GET /meeting_invitations" do
            it "lists my pending invitations" do
                get meeting_invitations_path

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Study Group", "Accept", "Decline")
            end

            it "does not list invitations I already answered" do
                invitation.update!(status: "declined")

                get meeting_invitations_path

                expect(response.body).not_to include("Study Group")
            end
        end

        describe "PATCH /meeting_invitations/:id" do
            it "accepts an invitation" do
                patch meeting_invitation_path(invitation), params: { response: "accepted" }

                expect(invitation.reload.status).to eq("accepted")
                expect(response).to redirect_to(meeting_invitations_path)
            end

            it "accepts an overlapping invitation and mentions the overlap" do
                Event.create!(user: bob, event_name: "Bob Lab", start_time: start_at + 30.minutes,
                              end_time: start_at + 90.minutes)

                patch meeting_invitation_path(invitation), params: { response: "accepted" }

                expect(invitation.reload.status).to eq("accepted")
                expect(flash[:notice]).to include("This event overlaps with Bob Lab.")
            end

            it "declines an invitation" do
                patch meeting_invitation_path(invitation), params: { response: "declined" }

                expect(invitation.reload.status).to eq("declined")
            end

            it "rejects an unknown response" do
                patch meeting_invitation_path(invitation), params: { response: "maybe" }

                expect(invitation.reload.status).to eq("pending")
                expect(flash[:alert]).to eq("Invalid response.")
            end

            it "reports a missing invitation as unavailable" do
                patch meeting_invitation_path(id: 0), params: { response: "accepted" }

                expect(flash[:alert]).to eq("This invitation is no longer available.")
            end

            it "reports an invitation whose event was deleted as unavailable" do
                event.destroy

                patch meeting_invitation_path(invitation), params: { response: "accepted" }

                expect(flash[:alert]).to eq("This invitation is no longer available.")
            end
        end
    end

    context "when signed in as a student who was not invited" do
        it "cannot respond to someone else's invitation" do
            Friend.create!(user: alice, friend: bob, status: "active")
            invitation = MeetingInvitation.create!(event: event, sender: alice, recipient: bob)
            sign_in carol

            patch meeting_invitation_path(invitation), params: { response: "accepted" }

            expect(invitation.reload.status).to eq("pending")
            expect(flash[:alert]).to eq("You are not allowed to respond to this invitation.")
        end
    end
end
