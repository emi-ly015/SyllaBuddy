class PeerConnectionsController < ApplicationController
  before_action :authenticate_user!

  def index
    @search = params[:search].to_s.strip
    return if @search.blank?

    @course = Course.find_by(course_code: @search)
    @peers = @course.peers_for(current_user) if @course
  end
end
