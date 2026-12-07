require "rails_helper"

RSpec.describe Event, type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }

  it "is unconfirmed when it is created" do
    event = Event.create!(user: user, event_name: "Midterm Exam", event_type: "exam", event_time: Time.current)

    expect(event).not_to be_confirmed
    expect(event.review_label).to eq("Unconfirmed")
  end

  it "is labeled Confirmed after the student confirms it" do
    event = Event.create!(user: user, event_name: "Midterm Exam", event_type: "exam", event_time: Time.current, confirmed: true)

    expect(event.review_label).to eq("Confirmed")
  end
end
