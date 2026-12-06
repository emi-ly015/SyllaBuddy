require "rails_helper"

RSpec.describe "Courses", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:valid_params) do
        { course: { course_name: "Intro to Databases", course_code: "CS-UY 4523", subject: "Computer Science" } }
    end

    context "when signed in" do
        before { sign_in alice }

        describe "GET /courses" do
            it "lists my courses for the current semester" do
                Course.enroll(alice, valid_params[:course])

                get courses_path

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("course_list", "Intro to Databases", "Add Course")
            end
        end

        describe "GET /courses/new" do
            it "renders the form" do
                get new_course_path

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Course name", "Course code", "Subject", "Timings", "Save Course")
            end
        end

        describe "POST /courses" do
            it "adds the course to my list" do
                expect { post courses_path, params: valid_params }.to change(alice.courses, :count).by(1)

                expect(response).to redirect_to(courses_path)
                expect(flash[:notice]).to eq("Course was successfully added.")
            end

            it "saves a course without meeting times" do
                post courses_path, params: valid_params

                expect(Course.last.timings).to be_blank
            end

            it "rejects a blank course name" do
                expect {
                    post courses_path, params: { course: valid_params[:course].merge(course_name: "") }
                }.not_to change(Course, :count)

                expect(response).to have_http_status(422)
                expect(response.body).to include("Course name can&#39;t be blank.")
            end

            it "rejects a course I already have" do
                Course.enroll(alice, valid_params[:course])

                expect { post courses_path, params: valid_params }.not_to change(Enrollment, :count)

                expect(response).to have_http_status(422)
                expect(response.body).to include("You have already added this course.")
            end
        end

        let(:course_attrs) { valid_params[:course] }
        let(:bob) { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
        let(:past_course) do
            Course.create!(course_name: "Old Course", course_code: "CS-UY 1000", semester: "Spring 2020").tap do |c|
                Enrollment.create!(user: alice, course: c)
            end
        end

        describe "GET /courses/:id/edit" do
            it "renders the form for my course" do
                get edit_course_path(Course.enroll(alice, course_attrs).course)

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Update Course")
            end

            it "refuses a course that is not on my list" do
                other = Course.create!(course_name: "Calculus I", course_code: "MA-UY 1024",
                                       semester: Course.current_semester)

                get edit_course_path(other)

                expect(response).to redirect_to(courses_path)
                expect(flash[:alert]).to eq("Course not found.")
            end

            it "refuses a previous-semester course" do
                get edit_course_path(past_course)

                expect(flash[:alert]).to eq("Courses from previous semesters cannot be changed.")
            end
        end

        describe "PATCH /courses/:id" do
            it "updates the meeting times" do
                course = Course.enroll(alice, course_attrs).course

                patch course_path(course), params: { course: { timings: "Mon 10:00-11:15" } }

                expect(course.reload.timings).to eq("Mon 10:00-11:15")
                expect(response).to redirect_to(courses_path)
                expect(flash[:notice]).to eq("Course was successfully updated.")
            end

            it "rejects a blank course code and keeps the old one" do
                course = Course.enroll(alice, course_attrs).course

                patch course_path(course), params: { course: { course_code: "" } }

                expect(response).to have_http_status(422)
                expect(response.body).to include("Course code can&#39;t be blank.")
                expect(course.reload.course_code).to eq("CS-UY 4523")
            end

            it "refuses a previous-semester course" do
                patch course_path(past_course), params: { course: { timings: "Tue 9:00" } }

                expect(past_course.reload.timings).to be_blank
                expect(flash[:alert]).to eq("Courses from previous semesters cannot be changed.")
            end
        end

        describe "DELETE /courses/:id" do
            it "removes the course from my list only" do
                course = Course.enroll(alice, course_attrs).course
                Course.enroll(bob, course_attrs)

                expect { delete course_path(course) }.to change(alice.courses, :count).by(-1)

                expect(Course.exists?(course.id)).to be true
                expect(bob.courses).to include(course)
                expect(response).to redirect_to(courses_path)
            end

            it "refuses a course that is not on my list" do
                other = Course.create!(course_name: "Calculus I", course_code: "MA-UY 1024",
                                       semester: Course.current_semester)

                expect { delete course_path(other) }.not_to change(Enrollment, :count)

                expect(flash[:alert]).to eq("Course not found.")
            end

            it "refuses a previous-semester course" do
                past_course

                expect { delete course_path(past_course) }.not_to change(Enrollment, :count)

                expect(flash[:alert]).to eq("Courses from previous semesters cannot be changed.")
            end
        end
    end

    context "when signed out" do
        it "redirects to sign in" do
            get courses_path

            expect(response).to redirect_to(new_user_session_path)
        end
    end
end