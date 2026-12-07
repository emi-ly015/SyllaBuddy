require "rails_helper"

RSpec.describe Enrollment, type: :model do
    let(:user) do
        User.create!(
            email: "peer@nyu.edu",
            password: "password123"
        )
    end

    let(:course) do
        Course.create!(
            course_code: "CS4513",
            course_name: "Software Engineering"
        )
    end

    it "allows a student to enroll in a current course" do
        enrollment = Enrollment.create!(
            user: user,
            course: course,
            status: "current"
        )

        expect(enrollment).to be_persisted
        expect(enrollment.user).to eq(user)
        expect(enrollment.course).to eq(course)
    end

    it "allows a student to record a completed course" do
        enrollment = Enrollment.create!(
            user: user,
            course: course,
            status: "completed"
        )

        expect(enrollment).to be_persisted
        expect(enrollment.status).to eq("completed")
    end

    it "rejects an invalid enrollment status" do
        enrollment = Enrollment.new(
            user: user,
            course: course,
            status: "invalid"
        )

        expect(enrollment).not_to be_valid
    end

    it "defaults to current when no status is provided" do
        enrollment = Enrollment.create!(
            user: user,
            course: course
        )

        expect(enrollment).to be_persisted
        expect(enrollment.status).to eq("current")
    end
end
