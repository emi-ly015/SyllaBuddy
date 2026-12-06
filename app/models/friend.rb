class Friend < ApplicationRecord
    STATUSES = %w[pending active].freeze

    belongs_to :user
    belongs_to :friend, class_name: "User"

    attribute :status, :string, default: "pending"

    scope :active, -> { where(status: "active") }

    validates :status, inclusion: { in: STATUSES }
    validate :not_self
    validate :no_existing_request_between_users, on: :create

    private

    def not_self
        errors.add(:friend_id, "You cannot send a friend request to yourself.") if user_id == friend_id
    end

    def no_existing_request_between_users
        return unless Friend.where(user_id: user_id, friend_id: friend_id)
                            .or(Friend.where(user_id: friend_id, friend_id: user_id)).exists?

        errors.add(:base, "Request already pending.")
    end
end
