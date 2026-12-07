class SyncGoogleCalendarChangesJob < ApplicationJob
    queue_as :default

    def perform(connection)
        calendar_service = GoogleCalendarService.new(connection: connection)
        changes = calendar_service.fetch_changes

        Event.transaction do
            changes[:events].each do |remote_event|
                synchronize_event(connection, remote_event)
            end

            connection.update!(sync_token: changes[:next_sync_token])
        end
    end

    private
    def synchronize_event(connection, remote_event)
        return unless syncable_remote_event?(remote_event)

        event = connection.user.events.find_by(
            google_calendar_event_id: remote_event.id
        )

        return unless event

        event.assign_attributes(event_attributes(event, remote_event))
        event.save! if event.changed?
    end

    def syncable_remote_event?(remote_event)
        remote_event.id.present? &&
            remote_event.status != "cancelled" &&
            remote_event.start&.date_time.present? &&
            remote_event.end&.date_time.present?
    end

    def event_attributes(event, remote_event)
        start_time = Time.zone.parse(remote_event.start.date_time.to_s)
        end_time = Time.zone.parse(remote_event.end.date_time.to_s)

        if event.end_time.nil? &&
            end_time == start_time + GoogleCalendarService::DEFAULT_EVENT_DURATION
            end_time = nil
        end

        {
            event_name: remote_event.summary,
            event_time: start_time,
            end_time: end_time,
            location: remote_event.location
        }
    end
end
