class Event < ApplicationRecord
    belongs_to :user
    has_many :meeting_invitations, dependent: :destroy

    alias_attribute :start_time, :event_time

    scope :in_week, ->(date) { where(event_time: date.in_time_zone.all_week) }
    scope :this_week, -> { in_week(Date.current) }

    validates :event_name, presence: true
    validates :end_time,
        comparison: { greater_than: :start_time, message: "must be after start time" },
        allow_nil: true,
        if: -> { start_time.present? }
end
