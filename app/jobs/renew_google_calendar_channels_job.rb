class RenewGoogleCalendarChannelsJob < ApplicationJob
  queue_as :default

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
    channel_valid = [ connection.channel_id, connection.resource_id, connection.channel_token ].all?(&:present?) &&
    connection.channel_expires_at.present? && connection.channel_expires_at > 1.hour.from_now

    unless channel_valid
      GoogleCalendarService.new(connection: connection).register_channel
    end

    SyncGoogleCalendarChangesJob.perform_later(connection)
  rescue GoogleCalendarService::Error => error
    Rails.logger.warn("Google Calendar channel registration failed: #{error.message}")
  end
end
