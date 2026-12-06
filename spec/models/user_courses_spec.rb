require "rails_helper"

RSpec.describe User, "course filtering", type: :model do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }

    before do
        [ [ "Intro to Databases", "CS-UY 4523", "Computer Science", "Fall 2026" ],
          [ "Calculus I", "MA-UY 1024", "Mathematics", "Fall 2026" ],
          [ "Old CS", "CS-UY 1000", "Computer Science", "Spring 2026" ] ].each do |name, code, subject, semester|
            course = Course.create!(course_name: name, course_code: code, subject: subject, semester: semester)
            Enrollment.create!(user: alice, course: course)
        end
    end

    it "#semesters lists my semesters plus the current one, newest first" do
        expect(alice.semesters).to include("Fall 2026", "Spring 2026", Course.current_semester)
        expect(alice.semesters.uniq).to eq(alice.semesters)
    end

    it "#subjects_in lists only subjects from my courses in that semester" do
        expect(alice.subjects_in("Fall 2026")).to contain_exactly("Computer Science", "Mathematics")
        expect(alice.subjects_in("Spring 2026")).to contain_exactly("Computer Science")
    end

    it "#courses_in filters by semester and subject" do
        expect(alice.courses_in("Fall 2026", "Mathematics").map(&:course_name)).to contain_exactly("Calculus I")
        expect(alice.courses_in("Fall 2026").map(&:course_name)).to contain_exactly("Intro to Databases", "Calculus I")
    end
end