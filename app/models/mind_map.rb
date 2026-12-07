class MindMap < ApplicationRecord
  belongs_to :user

  def courses
    data.fetch("courses", [])
  end

  def links
    data.fetch("links", [])
  end
end
