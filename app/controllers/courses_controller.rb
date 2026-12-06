class CoursesController < ApplicationController
    before_action :authenticate_user!

    def index
        @courses = current_user.courses_in(Course.current_semester)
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

    def edit
        @course = current_user.courses.find_by(id: params[:id])
        return redirect_to(courses_path, alert: "Course not found.") if @course.nil?
        return redirect_to(courses_path, alert: "Courses from previous semesters cannot be changed.") unless @course.current?
    end

    def update
        @course = current_user.courses.find_by(id: params[:id])
        return redirect_to(courses_path, alert: "Course not found.") if @course.nil?
        return redirect_to(courses_path, alert: "Courses from previous semesters cannot be changed.") unless @course.current?

        if @course.update(course_params)
            redirect_to courses_path, notice: "Course was successfully updated."
        else
            render :edit, status: 422
        end
    end

    def destroy
        course = current_user.courses.find_by(id: params[:id])
        return redirect_to(courses_path, alert: "Course not found.") if course.nil?
        return redirect_to(courses_path, alert: "Courses from previous semesters cannot be changed.") unless course.current?

        current_user.enrollments.find_by!(course: course).destroy
        redirect_to courses_path, notice: "Course was removed from your list."
    end

    private

    def course_params
        params.require(:course).permit(:course_name, :course_code, :subject, :timings)
    end
end