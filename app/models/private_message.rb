class PrivateMessage < ApplicationRecord
    belongs_to :sender, class_name: "User"
    belongs_to :recipient, class_name: "User"

    validates :content, presence: true

    after_create_commit :schedule_notification

    private

    def schedule_notification
        PrivateMessageNotificationJob.perform_later(id)
    end
end
