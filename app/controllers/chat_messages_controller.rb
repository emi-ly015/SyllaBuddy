class ChatMessagesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_syllabus

  def index
    @events = @syllabus.events
    @greeting = ReviewChatbot.greeting_for(@syllabus)
  end

  private

  def set_syllabus
    @syllabus = current_user.syllabi.find_by(id: params[:syllabus_id])
    redirect_to root_path, alert: "You do not have access to this syllabus" if @syllabus.nil?
  end
end
