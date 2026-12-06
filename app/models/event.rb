class Event < ApplicationRecord
    belongs_to :user

    alias_attribute :start_time, :event_time

    scope :this_week, -> { where(event_time: Time.current.all_week) }

    validates :event_name, presence: true
    validate :end_time_after_start_time

    private

    def end_time_after_start_time
        return if end_time.blank? || start_time.blank?

        errors.add(:end_time, "must be after start time") unless end_time > start_time
    end
end
