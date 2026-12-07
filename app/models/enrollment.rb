class Enrollment < ApplicationRecord
  STATUSES = %w[current completed].freeze

  belongs_to :user
  belongs_to :course

  validates :status, inclusion: { in: STATUSES }
end
