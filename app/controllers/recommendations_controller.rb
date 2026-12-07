class RecommendationsController < ApplicationController
  before_action :authenticate_user!

  def create
    unless current_user.pro?
      redirect_to assistant_path, alert: "Upgrade to Pro to use the Career Assistant."
      return
    end

    @saved_projects = current_user.saved_projects
    @recommendation_request = ProjectRecommendationRequest.new(resume: params[:resume].presence, skills: params[:skills].presence)

    if @recommendation_request.valid?
      @projects = CareerAssistant.client.recommend_projects(resume: @recommendation_request.resume, skills: @recommendation_request.skills)
      render "assistants/show"
    else
      render "assistants/show", status: :unprocessable_content
    end
  end
end
