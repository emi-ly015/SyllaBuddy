class EventsController < ApplicationController
    before_action :authenticate_user!

    def new
        @event = current_user.events.build
    end

    def create
        @event = current_user.events.build(event_params)

        if @event.save
            redirect_to user_timetable_path(current_user, date: @event.start_time&.to_date),
                notice: "Event was successfully added."
        else
            render :new, status: 422
        end
    end

    def edit
        @event = Event.find(params[:id])
        deny_access unless @event.user == current_user
    end

    def update
        @event = Event.find(params[:id])
        return deny_access unless @event.user == current_user

        if @event.update(event_params)
            redirect_to user_timetable_path(current_user, date: @event.start_time&.to_date),
                notice: "Event was successfully updated."
        else
            render :edit, status: 422
        end
    end

    private

    def event_params
        params.require(:event).permit(:event_name, :event_type, :location, :start_time, :end_time)
    end

    def deny_access
        redirect_to user_timetable_path(current_user), alert: "You are not allowed to change this event."
    end
end