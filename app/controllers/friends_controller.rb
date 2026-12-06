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

    def index
        @friends = current_user.friends
        @incoming_requests = current_user.received_requests.pending.includes(:user)
        @sent_requests = current_user.sent_requests.pending.includes(:friend)
    end

    def update
        friendship = Friend.find_by(id: params[:id])

        if friendship.nil?
            redirect_to friends_path, alert: "This request is no longer available."
        elsif friendship.friend_id != current_user.id
            redirect_to friends_path, alert: "You are not allowed to respond to this request."
        else
            friendship.update!(status: "active")
            redirect_to friends_path, notice: "You are now friends with #{full_name(friendship.user)}."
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