class FriendsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_recipient, only: :create
    before_action :set_friend_request, only: %i[update]
    before_action :require_recipient, only: %i[update]
    before_action :set_other_student, only: :destroy

    def create
        friendship = current_user.sent_requests.build(friend: @recipient)

        if friendship.save
            redirect_to user_path(@recipient), notice: "Friend request sent to #{@recipient.full_name}."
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
        @friend_request.update!(status: "active")
        redirect_to friends_path, notice: "You are now friends with #{@friend_request.user.full_name}."
    end

    def destroy
        friendship = current_user.friendship_with(@other_student)

        if friendship.nil?
            redirect_to friends_path, alert: "You are not friends with #{@other_student.full_name}."
        else
            friendship.destroy
            redirect_to friends_path, notice: "You are no longer friends with #{@other_student.full_name}."
        end
    end

    private

    def set_other_student
        @other_student = User.find(params[:id])
    end

    def set_friend_request
        @friend_request = Friend.find_by(id: params[:id])
        redirect_to friends_path, alert: "This request is no longer available." if @friend_request.nil?
    end

    def require_recipient
        return if @friend_request.friend_id == current_user.id

        redirect_to friends_path, alert: "You are not allowed to respond to this request."
    end

    def set_recipient
        @recipient = User.find(params[:friend_id])
    end

    def error_message_for(friendship)
        friendship.errors.messages.values.flatten.to_sentence
    end
end
