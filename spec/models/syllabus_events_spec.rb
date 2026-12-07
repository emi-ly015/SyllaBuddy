require "rails_helper"

RSpec.describe Syllabus, type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  def add_event(name, time)
    Event.create!(user: user, course: course, syllabus: syllabus, event_name: name, event_type: "exam", event_time: time)
  end

  it "lists its events in date order" do
    midterm = add_event("Midterm Exam", Time.zone.parse("2026-10-15 10:00"))
    proposal = add_event("Project Proposal Due", Time.zone.parse("2026-09-30 23:59"))

    expect(syllabus.events).to eq([ proposal, midterm ])
  end

  it "removes its events when it is deleted" do
    add_event("Midterm Exam", Time.zone.parse("2026-10-15 10:00"))

    expect { syllabus.destroy }.to change(Event, :count).by(-1)
  end

  it "is completed only when extraction has finished" do
    expect(syllabus).to be_completed

    syllabus.update!(status: "processing")
    expect(syllabus).not_to be_completed
  end

  it "keeps events that were not extracted from a syllabus valid" do
    event = Event.new(user: user, event_name: "Study group", event_type: "personal", event_time: Time.current)

    expect(event).to be_valid
  end
end
