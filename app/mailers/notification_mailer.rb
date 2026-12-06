class NotificationMailer < ApplicationMailer
    def event_reminder(event)
        @event = event

        mail(
            to: @event.user.email,
            subject: "Reminder: #{@event.event_name}"
        )
    end

    def weekly_summary(user, events)
        @user = user
        @events = events

        mail(
            to: @user.email,
            subject: "Weekly Schedule Summary"
        )
    end
end
