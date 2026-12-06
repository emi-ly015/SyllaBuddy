require "rails_helper"

RSpec.describe Course, type: :model do
    let(:attrs) do
        { course_name: "Intro to Databases", course_code: "CS-UY 4523",
          subject: "Computer Science", semester: "Fall 2026" }
    end

    it "is valid with a name, code, subject and semester" do
        expect(Course.new(attrs)).to be_valid
    end

    it "is valid without meeting times" do
        expect(Course.new(attrs.merge(timings: nil))).to be_valid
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

    it "rejects the same code twice in one semester" do
        Course.create!(attrs)

        expect(Course.new(attrs)).not_to be_valid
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
end