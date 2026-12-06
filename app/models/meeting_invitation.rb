class MeetingInvitation < ApplicationRecord
    STATUSES = %w[pending accepted declined].freeze

    belongs_to :event
    belongs_to :sender, class_name: "User"
    belongs_to :recipient, class_name: "User"

    attribute :status, :string, default: "pending"
    scope :pending, -> { where(status: "pending") }
    scope :accepted, -> { where(status: "accepted") }

    validates :status, inclusion: { in: STATUSES }
    validates :recipient_id, uniqueness: { scope: :event_id, message: "Invitation already sent." }
    validate :recipient_is_a_friend
    validate :sender_owns_event

    private

    def recipient_is_a_friend
        return if sender.nil? || recipient.nil?

        errors.add(:recipient_id, "You can only invite friends.") unless sender.friends_with?(recipient)
    end

    def sender_owns_event
        return if event.nil? || sender.nil?

        errors.add(:event_id, "You are not allowed to change this event.") unless event.user_id == sender_id
    end
end