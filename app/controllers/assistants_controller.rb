class AssistantsController < ApplicationController
  before_action :authenticate_user!

  def show
    @saved_projects = current_user.saved_projects
    @recommendation_request = ProjectRecommendationRequest.new
  end
end
