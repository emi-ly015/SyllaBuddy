class SyllabiController < ApplicationController
  before_action :authenticate_user!
  before_action :enforce_upload_limit, only: :create
  before_action :set_syllabus, only: %i[show retry_extraction]

  def new
    @syllabus = current_user.syllabi.new
  end

  def create
    @syllabus = current_user.syllabi.new(syllabus_params)

    if @syllabus.save
      ExtractSyllabusEventsJob.perform_later(@syllabus)
      redirect_to @syllabus
    else
      render :new, status: :unprocessable_content
    end
  end

  def show
  end

  def retry_extraction
    if @syllabus.retry_extraction
      redirect_to @syllabus
    else
      redirect_to @syllabus, alert: "This syllabus is already being processed."
    end
  end

  private

  def set_syllabus
    @syllabus = current_user.syllabi.find(params[:id])
  end

  def syllabus_params
    params.expect(syllabus: [ :course_id, :file ])
  end

  def enforce_upload_limit
    return if current_user.can_upload_syllabus?

    @syllabus = current_user.syllabi.new
    @limit_reached = true
    flash.now[:alert] = "You have reached your monthly upload limit"
    render :new, status: :unprocessable_content
  end
end
