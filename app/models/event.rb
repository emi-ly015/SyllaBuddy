class Event < ApplicationRecord
    belongs_to :user

    scope :this_week, -> { where(event_time: Time.current.all_week) }

    after_save_commit :schedule_reminder,
        if: :reminder_schedule_changed?

    def reminder_eligible?
        notifications_enabled? && status == "active"
    end

    def reminder_time
        event_time - 24.hours
    end

    private

    def reminder_schedule_changed?
        saved_change_to_event_time? ||
            saved_change_to_notifications_enabled? ||
            saved_change_to_status? ||
            saved_change_to_user_id?
    end

    def schedule_reminder
        return unless reminder_eligible?
        return unless event_time
        return if reminder_time < Time.current

        EventReminderJob.set(
            wait_until: reminder_time
        ).perform_later(id, event_time)
    end
end
