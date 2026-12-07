class PrivateMessageNotificationJob < ApplicationJob
    queue_as :default

    def perform(message_id)
        message = PrivateMessage.find_by(id: message_id)

        return unless message

        message.with_lock do
            recipient = message.recipient

            return unless recipient.message_email_notifications_enabled?

            notification = recipient.notifications.find_or_create_by!(
                notification_type: "private_message",
                message_id: message.id
            )

            return if notification.status == "sent"

            NotificationMailer.private_message(message).deliver_now

            notification.update!(
                status: "sent",
                sent_at: Time.current
            )
        end
    end
end
