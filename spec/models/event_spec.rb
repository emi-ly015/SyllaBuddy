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
end
