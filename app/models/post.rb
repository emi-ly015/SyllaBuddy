class Post < ApplicationRecord
  VISIBILITIES = %w[public private].freeze

  belongs_to :user

  validates :content, presence: true
  validates :visibility, inclusion: { in: VISIBILITIES }

  def self.visible_to(user)
    allowed_ids = user.friends.map(&:id) + [ user.id ]

    where(visibility: "public")
      .or(where(user_id: allowed_ids))
  end
end
