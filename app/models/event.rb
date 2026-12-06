class Event < ApplicationRecord
    belongs_to :user

    alias_attribute :start_time, :event_time

    scope :this_week, -> { where(event_time: Time.current.all_week) }

    validates :event_name, presence: true
    validates :end_time,
        comparison: { greater_than: :start_time, message: "must be after start time" },
        allow_nil: true,
        if: -> { start_time.present? }
end
