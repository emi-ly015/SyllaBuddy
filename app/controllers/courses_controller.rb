class CoursesController < ApplicationController
    before_action :authenticate_user!
    before_action :set_course, only: %i[edit update destroy]
    before_action :require_current_semester, only: %i[edit update destroy]

    def index
        @semester = params[:semester].presence || Course.current_semester
        @subject = params[:subject].presence
        @courses = current_user.courses_in(@semester, @subject)
        @semesters = current_user.semesters
        @subjects = current_user.subjects
        @empty_message = @subject ? "No courses found." : "No courses this semester."
        @timings = current_user.timings_by_course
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
            enrollment.errors.each { |error| @course.errors.add(:base, error.message) }
            render :new, status: 422
        end
    end

    def edit; end

    def update
        if @course.update(course_params.except(:timings))
            @enrollment.update(timings: course_params[:timings]) if course_params.key?(:timings)
            redirect_to courses_path, notice: "Course was successfully updated."
        else
            render :edit, status: 422
        end
    end

    def destroy
        @enrollment.destroy
        redirect_to courses_path, notice: "Course was removed from your list."
    end

    private

    def course_params
        params.require(:course).permit(:course_name, :course_code, :subject, :timings)
    end

    def set_course
        @enrollment = current_user.enrollments.find_by(course_id: params[:id])
        return redirect_to courses_path, alert: "Course not found." if @enrollment.nil?

        @course = @enrollment.course
    end

    def require_current_semester
        return if @course.current?

        redirect_to courses_path, alert: "Courses from previous semesters cannot be changed."
    end
end
