class Friend < ApplicationRecord
    STATUSES = %w[pending active].freeze

    belongs_to :user
    belongs_to :friend, class_name: "User"

    attribute :status, :string, default: "pending"

    scope :active, -> { where(status: "active") }
    scope :pending, -> { where(status: "pending") }
    scope :between, ->(a_id, b_id) {
        where(user_id: a_id, friend_id: b_id).or(where(user_id: b_id, friend_id: a_id))
    }

    validates :status, inclusion: { in: STATUSES }
    validates :friend_id,
        comparison: { other_than: :user_id, message: "You cannot send a friend request to yourself." },
        allow_nil: true
    validate :no_existing_request_between_users, on: :create

    private

    def no_existing_request_between_users
        errors.add(:base, "Request already pending.") if Friend.between(user_id, friend_id).exists?
    end
end
