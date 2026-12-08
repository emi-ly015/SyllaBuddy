class SyncGoogleCalendarChangesJob < ApplicationJob
  queue_as :default

  def perform(connection)
    changes = GoogleCalendarService.new(connection: connection).fetch_changes

    Event.transaction do
      changes[:events].each do |remote_event|
        synchronize_event(connection, remote_event)
      end

      connection.update!(sync_token: changes[:next_sync_token])
    end
  end

  private

  def synchronize_event(connection, remote_event)
    return if remote_event.id.blank? || remote_event.status == "cancelled"
    return if remote_event.start&.date_time.blank? || remote_event.end&.date_time.blank?

    event = connection.user.events.find_by(google_calendar_event_id: remote_event.id)

    return unless event

    start_time = Time.zone.parse(remote_event.start.date_time.to_s)
    end_time = Time.zone.parse(remote_event.end.date_time.to_s)

    if event.end_time.nil? && end_time == start_time + 1.hour
      end_time = nil
    end

    event.assign_attributes(event_name: remote_event.summary, event_time: start_time,
      end_time: end_time, location: remote_event.location)
    event.save! if event.changed?
  end
end
