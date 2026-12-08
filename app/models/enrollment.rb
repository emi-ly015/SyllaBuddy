class Enrollment < ApplicationRecord
  STATUSES = %w[current completed].freeze

  belongs_to :user
  belongs_to :course

  validates :status, inclusion: { in: STATUSES }
  validates :course_id, uniqueness: { scope: :user_id, message: "You have already added this course." }
end
