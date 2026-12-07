class SavedProjectsController < ApplicationController
  before_action :authenticate_user!

  def create
    unless current_user.pro?
      redirect_to assistant_path, alert: "Upgrade to Pro to use the Career Assistant."
      return
    end

    current_user.saved_projects.create!(params.expect(saved_project: [ :title, :description, :skills ]))
    redirect_to assistant_path, notice: "Project saved."
  end
end
