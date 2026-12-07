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
        return if remote_event.id.blank?
        return if remote_event.status == 'cancelled'

        event = connection.user.events.find_by(google_calendar_event_id: remote_event.id)

        return unless event
        return if remote_event.start&.date_time.blank?
        return if remote_event.end&.date_time.blank?

        start_time = Time.zone.parse(remote_event.start.date_time.to_s)
        end_time = Time.zone.parse(remote_event.end.date_time.to_s)

        if event.end_time.nil? &&
            end_time == start_time + GoogleCalendarService::DEFAULT_EVENT_DURATION
            end_time = nil
        end

        event.assign_attributes(
            event_name: remote_event.summary,
            event_time: start_time,
            end_time: end_time,
            location: remote_event.location
        )

        event.save! if event.changed?
    end
end