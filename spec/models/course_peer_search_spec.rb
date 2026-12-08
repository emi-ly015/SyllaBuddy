require "rails_helper"

RSpec.describe Course, type: :model do
  let(:course) do
    Course.create!(
      course_code: "CS4513",
      course_name: "Software Engineering"
    )
  end

  let(:alice) do
    User.create!(email: "alice@nyu.edu", password: "password123")
  end

  let(:steven) do
    User.create!(email: "steven@nyu.edu", password: "password123")
  end

  let(:charlotte) do
    User.create!(email: "charlotte@nyu.edu", password: "password123")
  end

  def enroll(student, status)
    Enrollment.create!(
      user: student,
      course: course,
      status: status
    )
  end

  it "finds currently enrolled peers" do
    enroll(steven, "current")
    expect(course.peers_for(alice)).to include(steven)
  end

  it "finds peers who previously took the course" do
    enroll(charlotte, "completed")
    expect(course.peers_for(alice)).to include(charlotte)
  end

  it "excludes the searching student" do
    enroll(alice, "current")
    enroll(steven, "current")

    expect(course.peers_for(alice)).to contain_exactly(steven)
  end
end
