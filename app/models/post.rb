class Post < ApplicationRecord
  VISIBILITIES = %w[public private].freeze

  belongs_to :user

  validates :content, presence: true
  validates :visibility, inclusion: { in: VISIBILITIES }
end
