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
    end

    context "when signed out" do
        it "redirects to sign in" do
            get courses_path

            expect(response).to redirect_to(new_user_session_path)
        end
    end
end