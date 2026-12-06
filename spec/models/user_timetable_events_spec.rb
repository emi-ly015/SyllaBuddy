require "rails_helper"

RSpec.describe User, "#timetable_events", type: :model do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:start_at) { Time.zone.local(2026, 12, 1, 10) }
    let(:own_event)   { Event.create!(user: alice, event_name: "Own", start_time: start_at) }
    let(:bobs_event)  { Event.create!(user: bob, event_name: "Bobs", start_time: start_at) }

    before { Friend.create!(user: alice, friend: bob, status: "active") }

    it "includes events I own" do
        expect(alice.timetable_events).to include(own_event)
    end

    it "includes events from invitations I accepted" do
        MeetingInvitation.create!(event: bobs_event, sender: bob, recipient: alice, status: "accepted")

        expect(alice.timetable_events).to include(bobs_event)
    end

    it "leaves out pending and declined invitations" do
        MeetingInvitation.create!(event: bobs_event, sender: bob, recipient: alice)

        expect(alice.timetable_events).not_to include(bobs_event)

        MeetingInvitation.find_by!(event: bobs_event).update!(status: "declined")

        expect(alice.timetable_events).not_to include(bobs_event)
    end
end
