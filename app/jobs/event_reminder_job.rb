class EventReminderJob < ApplicationJob
    queue_as :default

    def perform(event_id, scheduled_event_time)
        event = Event.find_by(id: event_id)

        return unless event

        event.with_lock do
            return unless deliverable?(event, scheduled_event_time)

            notification = find_or_create_notification(
                event,
                scheduled_event_time
            )

            return if notification.status == "sent"

            NotificationMailer.event_reminder(event).deliver_now

            notification.update!(
                status: "sent",
                sent_at: Time.current
            )
        end
    end

    private

    def deliverable?(event, scheduled_event_time)
        event.reminder_eligible? &&
            event.event_time == scheduled_event_time &&
            Time.current >= event.reminder_time &&
            Time.current < event.event_time
    end

    def find_or_create_notification(event, scheduled_event_time)
        event.user.notifications.find_or_create_by!(
            notification_type: "event_reminder",
            event_id: event.id,
            scheduled_event_time: scheduled_event_time
        )
    end
end
