class SyllabiController < ApplicationController
  before_action :authenticate_user!

  def new
    @syllabus = current_user.syllabi.new
  end

  def create
    @syllabus = current_user.syllabi.new(syllabus_params)

    unless current_user.can_upload_syllabus?
      @limit_reached = true
      flash.now[:alert] = "You have reached your monthly upload limit"
      render :new, status: :unprocessable_content
      return
    end

    if @syllabus.save
      ExtractSyllabusEventsJob.perform_later(@syllabus)
      redirect_to @syllabus
    else
      render :new, status: :unprocessable_content
    end
  end

  def show
    @syllabus = current_user.syllabi.find(params[:id])
  end

  private

  def syllabus_params
    params.expect(syllabus: [ :course_id, :file ])
  end
end
