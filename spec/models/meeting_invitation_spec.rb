require "rails_helper"

RSpec.describe MeetingInvitation, type: :model do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:carol) { User.create!(first_name: "User", last_name: "3", email: "user3@nyu.edu", password: "password123") }
    let(:start_at) { Time.zone.local(2026, 12, 1, 10) }
    let(:event) do
        Event.create!(user: alice, event_name: "Study Group", event_type: "personal",
                      start_time: start_at, end_time: start_at + 1.hour)
    end

    before { Friend.create!(user: alice, friend: bob, status: "active") }

    it "is valid when the owner invites a friend" do
        expect(MeetingInvitation.new(event: event, sender: alice, recipient: bob)).to be_valid
    end

    it "starts as pending" do
        expect(MeetingInvitation.new(event: event, sender: alice, recipient: bob).status).to eq("pending")
    end

    it "rejects inviting someone who is not a friend" do
        invitation = MeetingInvitation.new(event: event, sender: alice, recipient: carol)

        expect(invitation).not_to be_valid
        expect(invitation.errors[:recipient_id]).to include("You can only invite friends.")
    end

    it "rejects inviting the same student to the same event twice" do
        MeetingInvitation.create!(event: event, sender: alice, recipient: bob)
        duplicate = MeetingInvitation.new(event: event, sender: alice, recipient: bob)

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:recipient_id]).to include("Invitation already sent.")
    end

    it "rejects an invitation from someone who does not own the event" do
        Friend.create!(user: bob, friend: carol, status: "active")
        invitation = MeetingInvitation.new(event: event, sender: bob, recipient: carol)

        expect(invitation).not_to be_valid
    end

    it "rejects an unknown status" do
        expect(MeetingInvitation.new(event: event, sender: alice, recipient: bob, status: "maybe")).not_to be_valid
    end

    it "is removed when its event is deleted" do
        MeetingInvitation.create!(event: event, sender: alice, recipient: bob)

        expect { event.destroy }.to change(MeetingInvitation, :count).by(-1)
    end

    describe "scopes" do
        it "separates pending and accepted invitations" do
            Friend.create!(user: alice, friend: carol, status: "active")
            pending  = MeetingInvitation.create!(event: event, sender: alice, recipient: bob)
            accepted = MeetingInvitation.create!(event: event, sender: alice, recipient: carol, status: "accepted")

            expect(MeetingInvitation.pending).to contain_exactly(pending)
            expect(MeetingInvitation.accepted).to contain_exactly(accepted)
        end
    end

    describe "#respond" do
        let!(:invitation) { MeetingInvitation.create!(event: event, sender: alice, recipient: bob) }

        it "gives the recipient their own copy of the event when accepted" do
            expect { invitation.respond("accepted") }.to change(bob.events, :count).by(1)

            copy = bob.events.last
            expect(copy.event_name).to eq("Study Group")
            expect(copy.start_time).to eq(event.start_time)
            expect(copy.end_time).to eq(event.end_time)
        end

        it "keeps the copy after the original event is deleted" do
            invitation.respond("accepted")

            event.destroy

            expect(bob.events.pluck(:event_name)).to include("Study Group")
        end

        it "does not copy anything when declined" do
            invitation

            expect { invitation.respond("declined") }.not_to change(Event, :count)
        end

        it "does not copy twice when the invitation was already answered" do
            invitation.respond("accepted")

            expect { invitation.respond("accepted") }.not_to change(Event, :count)
        end
    end
end
