class MeetingInvitationsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_event, only: %i[new create]

    def new; end

    def create
        recipient = User.find_by(id: params[:recipient_id])
        invitation = MeetingInvitation.new(event: @event, sender: current_user, recipient: recipient)

        if recipient.nil?
            redirect_to event_path(@event), alert: "You can only invite friends."
        elsif invitation.save
            redirect_to event_path(@event),
                notice: "Meeting invitation sent to #{recipient.full_name}."
        else
            redirect_to event_path(@event), alert: invitation.errors.messages.values.flatten.to_sentence
        end
    end

    def index
        @invitations = current_user.received_invitations.pending.includes(:event, :sender)
    end

    def update
        invitation = MeetingInvitation.find_by(id: params[:id])

        if invitation.nil?
            redirect_to meeting_invitations_path, alert: "This invitation is no longer available."
        elsif invitation.recipient_id != current_user.id
            redirect_to meeting_invitations_path, alert: "You are not allowed to respond to this invitation."
        elsif params[:response] == "accepted"
            invitation.update!(status: "accepted")
            redirect_to meeting_invitations_path, notice: "Invitation accepted."
        elsif params[:response] == "declined"
            invitation.update!(status: "declined")
            redirect_to meeting_invitations_path, notice: "Invitation declined."
        else
            redirect_to meeting_invitations_path, alert: "Invalid response."
        end
    end

    private

    def set_event
        @event = current_user.events.find_by(id: params[:event_id])
        return if @event

        redirect_to user_timetable_path(current_user), alert: "You are not allowed to change this event."
    end
end
