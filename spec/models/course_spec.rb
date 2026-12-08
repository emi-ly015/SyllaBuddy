require "rails_helper"

RSpec.describe Course, type: :model do
    let(:attrs) do
        { course_name: "Intro to Databases", course_code: "CS-UY 4523",
          subject: "Computer Science", semester: "Fall 2026" }
    end

    it "is valid with a name, code, subject and semester" do
        expect(Course.new(attrs)).to be_valid
    end

    it "requires a course name" do
        course = Course.new(attrs.merge(course_name: ""))

        expect(course).not_to be_valid
        expect(course.errors[:course_name]).to include("can't be blank")
    end

    it "requires a course code" do
        course = Course.new(attrs.merge(course_code: ""))

        expect(course).not_to be_valid
        expect(course.errors[:course_code]).to include("can't be blank")
    end


    it "allows the same code in a different semester" do
        Course.create!(attrs)

        expect(Course.new(attrs.merge(semester: "Spring 2027"))).to be_valid
    end

    describe ".current_semester" do
        it "returns Spring for January to May" do
            expect(Course.current_semester(Date.new(2027, 1, 15))).to eq("Spring 2027")
            expect(Course.current_semester(Date.new(2027, 5, 31))).to eq("Spring 2027")
        end

        it "returns Summer for June to August" do
            expect(Course.current_semester(Date.new(2026, 6, 1))).to eq("Summer 2026")
            expect(Course.current_semester(Date.new(2026, 8, 31))).to eq("Summer 2026")
        end

        it "returns Fall for September to December" do
            expect(Course.current_semester(Date.new(2026, 9, 1))).to eq("Fall 2026")
            expect(Course.current_semester(Date.new(2026, 12, 5))).to eq("Fall 2026")
        end

        it "defaults to today" do
            expect(Course.current_semester).to eq(Course.current_semester(Date.current))
        end
    end

    describe ".enroll" do
        let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
        let(:other) { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
        let(:course_attrs) do
            { course_name: "Intro to Databases", course_code: "CS-UY 4523", subject: "Computer Science" }
        end

        it "creates the course in the current semester and enrolls the user" do
            enrollment = Course.enroll(user, course_attrs)

            expect(enrollment).to be_persisted
            expect(enrollment.course.semester).to eq(Course.current_semester)
            expect(user.courses).to contain_exactly(enrollment.course)
        end

        it "reuses an existing course with the same code and semester" do
            Course.enroll(user, course_attrs)

            expect { Course.enroll(other, course_attrs) }.not_to change(Course, :count)
            expect(other.courses.first.users).to contain_exactly(user, other)
        end

        it "does not enroll the same user twice" do
            Course.enroll(user, course_attrs)
            second = Course.enroll(user, course_attrs)

            expect(second).not_to be_persisted
            expect(second.errors[:course_id]).to include("You have already added this course.")
        end

        it "returns an unsaved enrollment with errors for a blank name" do
            enrollment = Course.enroll(user, course_attrs.merge(course_name: ""))

            expect(enrollment).not_to be_persisted
            expect(enrollment.course.errors[:course_name]).to include("can't be blank")
        end

        it "keeps meeting times per student on a shared course" do
            mine   = Course.enroll(user, course_attrs.merge(timings: "Mon 10:00"))
            theirs = Course.enroll(other, course_attrs.merge(timings: "Wed 14:00"))

            expect(theirs.course).to eq(mine.course)
            expect(mine.reload.timings).to eq("Mon 10:00")
            expect(theirs.reload.timings).to eq("Wed 14:00")
        end

        it "handles a double submit that slips past validation" do
            allow_any_instance_of(Enrollment).to receive(:save).and_raise(ActiveRecord::RecordNotUnique)

            enrollment = Course.enroll(user, course_attrs)

            expect(enrollment).not_to be_persisted
            expect(enrollment.errors[:course_id]).to include("You have already added this course.")
        end
    end

    describe "#current?" do
        it "is true for the current semester" do
            expect(Course.new(semester: Course.current_semester)).to be_current
        end

        it "is false for any other semester" do
            expect(Course.new(semester: "Spring 2020")).not_to be_current
        end
    end

    describe "scopes" do
        let!(:db)   { Course.create!(course_name: "Intro to Databases", course_code: "CS-UY 4523", subject: "Computer Science", semester: "Fall 2026") }
        let!(:calc) { Course.create!(course_name: "Calculus I", course_code: "MA-UY 1024", subject: "Mathematics", semester: "Fall 2026") }
        let!(:old)  { Course.create!(course_name: "Old CS", course_code: "CS-UY 1000", subject: "Computer Science", semester: "Spring 2026") }

        it ".in_semester keeps only that semester" do
            expect(Course.in_semester("Fall 2026")).to contain_exactly(db, calc)
        end

        it ".with_subject keeps only that subject" do
            expect(Course.with_subject("Computer Science")).to contain_exactly(db, old)
        end

        it ".with_subject ignores a blank subject" do
            expect(Course.with_subject("")).to contain_exactly(db, calc, old)
            expect(Course.with_subject(nil)).to contain_exactly(db, calc, old)
        end

        it "combines both scopes" do
            expect(Course.in_semester("Spring 2026").with_subject("Computer Science")).to contain_exactly(old)
        end
    end
end
