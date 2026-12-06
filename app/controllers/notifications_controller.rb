class NotificationsController < ApplicationController
    before_action :require_signed_in_user

    def settings
        @user = current_user
    end

    def update
        preferences = notification_params

        if ActiveModel::Type::Boolean.new.cast(
            preferences[:weekly_summaries_enabled]
        ) && !current_user.can?(:weekly_summary)
            redirect_to notifications_settings_path,
                alert: "A Pro subscription is required"
            return
        end

        if current_user.update(preferences)
            redirect_to notifications_settings_path,
                notice: "Notification settings updated successfully"
        else
            redirect_to notifications_settings_path,
                alert: "Unable to update notification settings"
        end
    end

    private

    def require_signed_in_user
        unless user_signed_in?
            redirect_to new_user_registration_path,
                alert: "You must be signed in to access notification settings"
        end
    end

    def notification_params
        params.require(:user).permit(
            :weekly_summaries_enabled,
            :message_email_notifications_enabled
        )
    end
end
