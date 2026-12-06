class CoursesController < ApplicationController
    before_action :authenticate_user!

    def index
        @courses = current_user.courses.where(semester: Course.current_semester).order(:course_name)
    end

    def new
        @course = Course.new
    end

    def create
        enrollment = Course.enroll(current_user, course_params.to_h.symbolize_keys)

        if enrollment.persisted?
            redirect_to courses_path, notice: "Course was successfully added."
        else
            @course = enrollment.course
            @enrollment_errors = enrollment.errors
            render :new, status: 422
        end
    end

    private

    def course_params
        params.require(:course).permit(:course_name, :course_code, :subject, :timings)
    end
end