class MeetingInvitation < ApplicationRecord
    STATUSES = %w[pending accepted declined].freeze

    belongs_to :event
    belongs_to :sender, class_name: "User"
    belongs_to :recipient, class_name: "User"

    attribute :status, :string, default: "pending"
    attr_reader :accepted_copy
    scope :pending, -> { where(status: "pending") }
    scope :accepted, -> { where(status: "accepted") }

    validates :status, inclusion: { in: STATUSES }
    validates :recipient_id, uniqueness: { scope: :event_id, message: "Invitation already sent." }
    validate :recipient_is_a_friend
    validate :sender_owns_event

    RESPONSES = { "accepted" => "accepted", "declined" => "declined" }.freeze

    def respond(answer)
        return false unless status == "pending" && RESPONSES.key?(answer)

        transaction do
            update!(status: RESPONSES.fetch(answer))
            copy_event_to_recipient if status == "accepted"
        end
        true
    end

    def recipient?(user)
        recipient_id == user.id
    end

    private

    def copy_event_to_recipient
        @accepted_copy = recipient.events.create!(
            event.slice(:event_name, :event_type, :location, :event_time, :end_time)
        )
    end

    def recipient_is_a_friend
        return if sender.nil? || recipient.nil?

        errors.add(:recipient_id, "You can only invite friends.") unless sender.friends_with?(recipient)
    end

    def sender_owns_event
        return if event.nil? || sender.nil?

        errors.add(:event_id, "You are not allowed to change this event.") unless event.user_id == sender_id
    end
end
