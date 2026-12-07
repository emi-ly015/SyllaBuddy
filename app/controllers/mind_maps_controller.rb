class MindMapsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def show
    @courses = current_user.courses
    @mind_map = current_user.mind_map
  end

  def create
    if !current_user.can_send_ai_message?
      redirect_to assistant_mind_map_path, alert: "You have reached your monthly AI message limit"
    else
      CareerAssistant.build_mind_map(current_user) if current_user.courses.any?
      redirect_to assistant_mind_map_path
    end
  rescue CareerAssistant::Error
    redirect_to assistant_mind_map_path, alert: "The assistant could not respond. Please try again."
  end
end
