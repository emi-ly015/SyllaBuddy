class Event < ApplicationRecord
    def reminder_eligible?
        notifications_enabled? && status == "active"
    end
end
