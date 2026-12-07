class RenewGoogleCalendarChannelsJob < ApplicationJob
    queue_as :default

    RENEWAL_THRESHOLD = 1.hour

    def perform(connection = nil)
        if connection
            renew_channel(connection)
        else
            GoogleCalendarConnection.find_each do |calendar_connection|
                renew_channel(calendar_connection)
            end
        end
    end

    private

    def renew_channel(connection)
        if renewal_required?(connection)
            watch_service = GoogleCalendarWatchService.new(
                connection: connection
            )

            watch_service.register_channel
        end

        SyncGoogleCalendarChangesJob.perform_later(connection)
    rescue GoogleCalendarWatchService::Error => error
        Rails.logger.warn(
            "Google Calendar channel registration failed for connection #{connection.id}: #{error.message}"
        )
    end

    def renewal_required?(connection)
        connection.channel_id.blank? ||
            connection.resource_id.blank? ||
            connection.channel_token.blank? ||
            connection.channel_expires_at.blank? ||
            connection.channel_expires_at <= RENEWAL_THRESHOLD.from_now
    end
end
