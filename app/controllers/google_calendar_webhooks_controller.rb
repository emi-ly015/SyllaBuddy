class GoogleCalendarWebhooksController < ApplicationController
    skip_forgery_protection only: :create

    def create
        channel_id = request.headers["X-Goog-Channel-ID"]

        return head :forbidden if channel_id.blank?

        connection = GoogleCalendarConnection.find_by(
            channel_id: channel_id
        )

        unless valid_notification?(connection)
            return head :forbidden
        end

        if request.headers["X-Goog-Resource-State"] == "exists"
            SyncGoogleCalendarChangesJob.perform_later(connection)
        end

        head :ok
    end

    private

    def valid_notification?(connection)
        return false unless connection
        return false unless connection.channel_expires_at.present?
        return false if connection.channel_expires_at <= Time.current

        resource_id = request.headers["X-Goog-Resource-ID"]
        channel_token = request.headers["X-Goog-Channel-Token"]

        return false if resource_id.blank?
        return false if channel_token.blank?
        return false if connection.channel_token.blank?
        return false unless connection.resource_id == resource_id

        ActiveSupport::SecurityUtils.secure_compare(
            connection.channel_token,
            channel_token
        )
    end
end
