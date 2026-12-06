require "rails_helper"

RSpec.describe Event, type: :model do
    let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }

    it "belongs to a user" do
        event = Event.new(user: user, event_name: "CS Midterm", event_type: "personal", event_time: Time.current)

        expect(event.user).to eq(user)
        expect(event).to be_valid
    end

    it "is invalid without a user" do
        event = Event.new(event_name: "CS Midterm", event_type: "personal", event_time: Time.current)

        expect(event).not_to be_valid
    end

    it "is listed in User#events" do
        event = Event.create!(user: user, event_name: "CS Midterm", event_type: "personal", event_time: Time.current)

        expect(user.events).to contain_exactly(event)
    end

    describe "validations" do
        let(:start_at) { Time.zone.local(2026, 12, 1, 10) }
        let(:attrs) do
            { user: user, event_name: "Study Group", event_type: "personal",
              start_time: start_at, end_time: start_at + 1.hour }
        end

        it "is valid with a name, start time and end time" do
            expect(Event.new(attrs)).to be_valid
        end

        it "requires an event name" do
            event = Event.new(attrs.merge(event_name: ""))

            expect(event).not_to be_valid
            expect(event.errors[:event_name]).to include("can't be blank")
        end

        it "requires the end time to be after the start time" do
            event = Event.new(attrs.merge(end_time: start_at - 1.hour))

            expect(event).not_to be_valid
            expect(event.errors[:end_time]).to include("must be after start time")
        end

        it "allows events without an end time (for example syllabus events)" do
            expect(Event.new(attrs.merge(end_time: nil))).to be_valid
        end

        it "exposes start_time as the existing event_time column" do
            event = Event.new(attrs)

            expect(event.event_time).to eq(start_at)
        end
    end
end
