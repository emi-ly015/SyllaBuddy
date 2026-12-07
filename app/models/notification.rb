class Notification < ApplicationRecord
  belongs_to :user

  validates :notification_type, inclusion: {
    in: %w[event_reminder weekly_summary private_message]
  }

  validates :status, inclusion: {
    in: %w[pending sent failed]
  }
end
