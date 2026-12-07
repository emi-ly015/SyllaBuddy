class ChatMessagesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_syllabus

  def index
    @events = @syllabus.events
    @greeting = ReviewChatbot.greeting_for(@syllabus)
    @messages = @syllabus.chat_messages
  end

  def create
    if !@syllabus.completed?
      redirect_to syllabus_chat_messages_path(@syllabus), alert: "The review chat will be available after extraction finishes."
    elsif params[:content].blank?
      redirect_to syllabus_chat_messages_path(@syllabus), alert: "Message cannot be empty"
    elsif !current_user.can_send_chatbot_message?
      redirect_to syllabus_chat_messages_path(@syllabus), alert: "You have reached your monthly message limit"
    else
      begin
        ReviewChatbot.new(@syllabus).reply_to(params[:content])
        redirect_to syllabus_chat_messages_path(@syllabus)
      rescue ReviewChatbot::Error
        redirect_to syllabus_chat_messages_path(@syllabus), alert: "The chatbot could not respond. Please try again."
      end
    end
  end

  private

  def set_syllabus
    @syllabus = current_user.syllabi.find_by(id: params[:syllabus_id])
    redirect_to root_path, alert: "You do not have access to this syllabus" if @syllabus.nil?
  end
end
