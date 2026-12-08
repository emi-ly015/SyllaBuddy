class AssistantRequest < ApplicationRecord
  KINDS = %w[project_recommendations mind_map cold_email].freeze
  STATUSES = %w[answered failed].freeze

  belongs_to :user

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
end
