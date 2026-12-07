class MindMapsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def show
    @courses = current_user.courses
    @mind_map = current_user.mind_map
  end

  def create
    CareerAssistant.build_mind_map(current_user) if current_user.courses.any?
    redirect_to assistant_mind_map_path
  end
end
