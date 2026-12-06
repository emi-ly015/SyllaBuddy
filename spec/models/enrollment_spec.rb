require "rails_helper"

RSpec.describe Enrollment, type: :model do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:course) do
        Course.create!(course_name: "Intro to Databases", course_code: "CS-UY 4523",
                       subject: "Computer Science", semester: "Fall 2026")
    end
    let(:other_course) do
        Course.create!(course_name: "Calculus I", course_code: "MA-UY 1024",
                       subject: "Mathematics", semester: "Fall 2026")
    end

    it "links a student to a course" do
        Enrollment.create!(user: alice, course: course)

        expect(alice.courses).to contain_exactly(course)
        expect(course.users).to contain_exactly(alice)
    end

    it "rejects the same student in the same course twice" do
        Enrollment.create!(user: alice, course: course)
        duplicate = Enrollment.new(user: alice, course: course)

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:course_id]).to include("You have already added this course.")
    end

    it "lets two students share one course" do
        Enrollment.create!(user: alice, course: course)

        expect(Enrollment.new(user: bob, course: course)).to be_valid
    end

    it "lets one student take several courses" do
        Enrollment.create!(user: alice, course: course)

        expect(Enrollment.new(user: alice, course: other_course)).to be_valid
    end

    it "keeps the course when an enrollment is removed" do
        enrollment = Enrollment.create!(user: alice, course: course)

        expect { enrollment.destroy }.not_to change(Course, :count)
    end
end
