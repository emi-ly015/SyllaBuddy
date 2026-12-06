class PrivateMessagesController < ApplicationController
    before_action :require_signed_in_user

    def show
        @message = PrivateMessage.find_by(id: params[:id])

        head :not_found unless message_accessible?
    end

    private
    def message_accessible?
        if @message
            @message.participant?(current_user)
        else
            previously_notified?
        end
    end

    def previously_notified?
        current_user.notifications.exists?(
            notification_type: "private_message",
            message_id: params[:id],
            status: "sent"
        )
    end

    def require_signed_in_user
        unless user_signed_in?
            redirect_to new_user_registration_path,
            alert: "You must be signed in to view private messages"
        end
    end
end
