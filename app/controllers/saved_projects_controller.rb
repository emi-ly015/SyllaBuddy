class SavedProjectsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def create
    current_user.saved_projects.create!(params.expect(saved_project: [ :title, :description, :skills ]))
    redirect_to assistant_path, notice: "Project saved."
  end
end
