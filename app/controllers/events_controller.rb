class EventsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_event, only: %i[edit update]
    before_action :require_owner, only: %i[edit update]
    before_action :set_event, only: %i[show edit update]
    before_action :require_owner, only: %i[show edit update]
    before_action :set_event, only: %i[show edit update destroy]
    before_action :require_owner, only: %i[show edit update destroy]

    def show; end

    def new
        @event = current_user.events.build
    end

    def create
        @event = current_user.events.build(event_params)

        if @event.save
            redirect_to timetable_path_for(@event),
                notice: [ "Event was successfully added.", @event.overlap_notice ].compact.join(" ")
        else
            render :new, status: 422
        end
    end

    def edit; end

    def update
        if @event.update(event_params)
            redirect_to timetable_path_for(@event),
                notice: [ "Event was successfully updated.", @event.overlap_notice ].compact.join(" ")
        else
            render :edit, status: 422
        end
    end

    def destroy
        @event.destroy
        redirect_to own_timetable_path, notice: "Event was successfully deleted."
    end

    private

    def set_event
        @event = Event.find(params[:id])
    end

    def require_owner
        return if @event.user == current_user

        redirect_to own_timetable_path, alert: "You are not allowed to change this event."
    end

    def timetable_path_for(event)
        user_timetable_path(event.user, date: event.start_time&.to_date)
    end

    def event_params
        params.require(:event).permit(:event_name, :event_type, :location, :start_time, :end_time)
    end

    def own_timetable_path
        user_timetable_path(current_user)
    end
end
