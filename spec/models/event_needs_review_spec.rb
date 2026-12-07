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

  it "needs review when the title is missing" do
    expect(event_with(event_name: nil)).to be_needs_review
  end

  it "can be saved without a title when it is an unconfirmed extracted event" do
    syllabus = Syllabus.create!(user: user, course: Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering"), status: "processing",
                                file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })

    expect(event_with(event_name: nil, syllabus: syllabus)).to be_valid
  end

  it "still needs a title when the student creates the event" do
    expect(event_with(event_name: nil)).not_to be_valid
  end

  it "is labeled Needs review instead of Unconfirmed when a field is missing" do
    expect(event_with(event_time: nil).review_label).to eq("Needs review")
  end
end
