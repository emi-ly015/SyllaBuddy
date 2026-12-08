require "rails_helper"

RSpec.describe User, type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  it "has the courses I added to my course list" do
    Enrollment.create!(user: user, course: course)

    expect(user.courses).to eq([ course ])
  end

  it "does not add the same course to my course list twice" do
    Enrollment.create!(user: user, course: course)

    expect(Enrollment.new(user: user, course: course)).not_to be_valid
  end
end
