class Event < ApplicationRecord
    belongs_to :user
    belongs_to :syllabus, optional: true
    belongs_to :course, optional: true
    has_many :meeting_invitations, dependent: :destroy
    alias_attribute :start_time, :event_time

    scope :in_week, ->(date) { where(event_time: date.in_time_zone.all_week) }
    scope :this_week, -> { in_week(Date.current) }

    validates :event_name, presence: true, unless: :extracted_and_unconfirmed?
    validates :end_time,
        comparison: { greater_than: :start_time, message: "must be after start time" },
        allow_nil: true,
        if: -> { start_time.present? }

    validates :google_calendar_event_id, uniqueness: { scope: :user_id }, allow_nil: true
    after_save_commit :schedule_reminder,
        if: :reminder_schedule_changed?

    def overlapping_events
        return Event.none if user_id.nil? || start_time.blank? || end_time.blank?

        Event.where(user_id: user_id)
             .where.not(id: id)
             .where("event_time < ? AND end_time > ?", end_time, start_time)
    end

    def overlap_notice
        names = overlapping_events.order(:event_time).pluck(:event_name)
        "This event overlaps with #{names.to_sentence}." if names.any?
    end

    def reminder_eligible?
        notifications_enabled? && status == "active"
    end

    def reminder_time
        event_time - 24.hours
    end
    def google_calendar_synced?
        google_calendar_event_id.present?
    end

    def eligible_for_google_calendar_sync?
        confirmed? || syllabus_id.nil?
    end

    def date_label
        event_time&.strftime("%Y-%m-%d")
    end

    def time_label
        event_time&.strftime("%-l:%M %p")
    end

    def needs_review?
        [ event_name, event_time, event_type ].any?(&:blank?)
    end

    def review_label
        return "Needs review" if needs_review?

        confirmed? ? "Confirmed" : "Unconfirmed"
    end

    private

    def extracted_and_unconfirmed?
        syllabus_id.present? && !confirmed?
    end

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
