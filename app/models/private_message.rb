class PrivateMessage < ApplicationRecord
    belongs_to :sender, class_name: "User"
    belongs_to :recipient, class_name: "User"

    validates :content, presence: true

    after_create_commit :schedule_notification

    def sender_name
        sender.first_name.presence || sender.email
    end

    def participant?(user)
        sender_id == user.id || recipient_id == user.id
    end

    private

    def schedule_notification
        PrivateMessageNotificationJob.perform_later(id)
    end
end
