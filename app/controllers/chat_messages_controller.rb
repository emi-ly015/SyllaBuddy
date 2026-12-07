class ChatMessagesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_syllabus

  def index
    @events = @syllabus.events
    @greeting = ReviewChatbot.greeting_for(@syllabus)
    @messages = @syllabus.chat_messages
    @messages_left = current_user.chatbot_messages_left
  end

  def create
    problem = reason_not_to_send

    if problem
      redirect_to review_chat_path, alert: problem
    else
      ReviewChatbot.new(@syllabus).reply_to(params[:content])
      redirect_to review_chat_path
    end
  rescue ReviewChatbot::Error
    redirect_to review_chat_path, alert: "The chatbot could not respond. Please try again."
  end

  private

  def set_syllabus
    @syllabus = current_user.syllabi.find_by(id: params[:syllabus_id])
    redirect_to root_path, alert: "You do not have access to this syllabus" if @syllabus.nil?
  end

  def reason_not_to_send
    return "The review chat will be available after extraction finishes." unless @syllabus.completed?
    return "Message cannot be empty" if params[:content].blank?

    "You have reached your monthly message limit" unless current_user.can_send_chatbot_message?
  end

  def review_chat_path
    syllabus_chat_messages_path(@syllabus)
  end
end
