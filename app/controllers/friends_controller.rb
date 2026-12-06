class FriendsController < ApplicationController
    before_action :authenticate_user!

    def create
        recipient = User.find(params[:friend_id])
        friendship = Friend.new(user: current_user, friend: recipient)

        if friendship.save
            redirect_to user_path(recipient),
                notice: "Friend request sent to #{recipient.first_name} #{recipient.last_name}."
        else
            redirect_to user_path(recipient),
                alert: friendship.errors.messages.values.flatten.to_sentence
        end
    end
end