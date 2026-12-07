class RecommendationsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def create
    @saved_projects = current_user.saved_projects
    @recommendation_request = ProjectRecommendationRequest.new(resume: params[:resume].presence, skills: params[:skills].presence)

    if !current_user.can_send_ai_message?
      flash.now[:alert] = "You have reached your monthly AI message limit"
      render "assistants/show", status: :unprocessable_content
    elsif @recommendation_request.valid?
      @projects = CareerAssistant.recommend_projects(current_user, @recommendation_request)
      render "assistants/show"
    else
      render "assistants/show", status: :unprocessable_content
    end
  rescue CareerAssistant::Error
    flash.now[:alert] = "The assistant could not respond. Please try again."
    render "assistants/show", status: :service_unavailable
  end
end
