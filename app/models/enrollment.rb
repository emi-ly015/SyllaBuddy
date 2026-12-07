class Enrollment < ApplicationRecord
  belongs_to :user
  belongs_to :course

  validates :status, inclusion: { in: %w[current completed] }
end
