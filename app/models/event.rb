class Event < ApplicationRecord
    belongs_to :user

    scope :this_week, -> { where(event_time: Time.current.all_week) }
end
