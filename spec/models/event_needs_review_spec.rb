require "rails_helper"

RSpec.describe Event, type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }

  def event_with(**attributes)
    Event.new({ user: user, event_name: "Final Exam", event_type: "exam", event_time: Time.zone.parse("2026-12-15 10:00") }.merge(attributes))
  end

  it "does not need review when the title, time and type are all there" do
    expect(event_with).not_to be_needs_review
  end

  it "needs review when the time is missing" do
    expect(event_with(event_time: nil)).to be_needs_review
  end

  it "needs review when the type is missing" do
    expect(event_with(event_type: nil)).to be_needs_review
  end

  it "is labeled Needs review instead of Unconfirmed when a field is missing" do
    expect(event_with(event_time: nil).review_label).to eq("Needs review")
  end
end
