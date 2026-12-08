class SavedProject < ApplicationRecord
  belongs_to :user

  validates :title, presence: true

  def skill_list
    skills.to_s.split(",").map(&:strip).reject(&:blank?)
  end
end
