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

    def private_message(message)
        @message = message
        @sender_name = message.sender.first_name.presence || message.sender.email

        mail(
            to: @message.recipient.email,
            subject: "New Private Message"
        )
    end
end
