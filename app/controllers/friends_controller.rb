class FriendsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_recipient, only: :create

    def create
        friendship = current_user.sent_requests.build(friend: @recipient)

        if friendship.save
            redirect_to user_path(@recipient), notice: "Friend request sent to #{full_name(@recipient)}."
        else
            redirect_to user_path(@recipient), alert: error_message_for(friendship)
        end
    end

    private

    def set_recipient
        @recipient = User.find(params[:friend_id])
    end

    def full_name(user)
        "#{user.first_name} #{user.last_name}"
    end

    def error_message_for(friendship)
        friendship.errors.messages.values.flatten.to_sentence
    end
end