class PrivateMessagesController < ApplicationController
    before_action :require_signed_in_user

    def show
        @message = PrivateMessage.find_by(id: params[:id])

        if @message
            unless @message.sender_id == current_user.id ||
                @message.recipient_id == current_user.id

                head :not_found
            end
        elsif !current_user.notifications.exists?(
            notification_type: "private_message",
            message_id: params[:id],
            status: "sent"
        )
            head :not_found
        end
    end

    private

    def require_signed_in_user
        unless user_signed_in?
            redirect_to new_user_registration_path,
            alert: "You must be signed in to view private messages"
        end
    end
end
