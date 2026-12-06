class EventReminderJob < ApplicationJob
    queue_as :default

    def perform(event_id, scheduled_event_time)
        event = Event.find_by(id: event_id)

        return unless event

        event.with_lock do
            return unless event.reminder_eligible?
            return unless event.event_time == scheduled_event_time
            return if Time.current < event.event_time - 24.hours
            return if Time.current >= event.event_time

            notification = event.user.notifications.find_or_create_by!(
                notification_type: "event_reminder",
                event_id: event.id,
                scheduled_event_time: scheduled_event_time
            )

            return if notification.status == "sent"

            NotificationMailer.event_reminder(event).deliver_now

            notification.update!(
                status: "sent",
                sent_at: Time.current
            )
        end
    end
end
