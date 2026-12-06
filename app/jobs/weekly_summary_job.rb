class WeeklySummaryJob < ApplicationJob
    queue_as :default

    def perform
        week_start = Date.current.next_week(:monday)

        User.where(weekly_summaries_enabled: true).find_each do |user|
            user.with_lock do
                next unless user.weekly_summaries_enabled?
                next unless user.can?(:weekly_summary)

                events = user.events_for_week(week_start).to_a

                next if events.empty?

                notification = user.notifications.find_or_create_by!(
                    notification_type: "weekly_summary",
                    summary_week_start: week_start
                )

                next if notification.status == "sent"

                NotificationMailer.weekly_summary(user, events).deliver_now

                notification.update!(status: "sent", sent_at: Time.current)
            end
        end
    end
end
