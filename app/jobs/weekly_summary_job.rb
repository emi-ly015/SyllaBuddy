class WeeklySummaryJob < ApplicationJob
    queue_as :default

    def perform
        week_start = Date.current.next_week(:monday)

        User.where(weekly_summaries_enabled: true).find_each do |user|
            deliver_summary(user, week_start)
        end
    end

    private

    def deliver_summary(user, week_start)
        user.with_lock do
            return unless eligible?(user)

            events = user.events_for_week(week_start).to_a

            return if events.empty?

            notification = find_or_create_notification(
                user,
                week_start
            )

            return if notification.status == "sent"

            NotificationMailer.weekly_summary(user, events).deliver_now

            notification.update!(
                status: "sent",
                sent_at: Time.current
            )
        end
    end

    def eligible?(user)
        user.weekly_summaries_enabled? &&
            user.can?(:weekly_summary)
    end

    def find_or_create_notification(user, week_start)
        user.notifications.find_or_create_by!(
            notification_type: "weekly_summary",
            summary_week_start: week_start
        )
    end
end
