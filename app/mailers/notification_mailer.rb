class NotificationMailer < ApplicationMailer
    def event_reminder(event)
        @event = event

        mail(
            to: @event.user.email,
            subject: "Reminder: #{@event.event_name}"
        )
    end
end
