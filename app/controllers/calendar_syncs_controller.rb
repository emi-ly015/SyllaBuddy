class CalendarSyncsController < ApplicationController
    before_action :authenticate_user!

    def create
        @event = current_user.events.find(params[:event_id])

        unless @event.eligible_for_google_calendar_sync?
            return redirect_to event_path(@event),
                alert: "Only confirmed events can be synced to Google Calendar."
        end

        connection = current_user.google_calendar_connection

        unless connection
            return redirect_to new_google_calendar_connection_path,
                alert: "A Google Calendar account has not been connected. Would you like to connect your account?"
        end

        if @event.google_calendar_synced?
            return redirect_to event_path(@event),
                notice: "This event has already been synced to Google Calendar."
        end

        calendar_service = GoogleCalendarService.new(connection: connection)
        google_event_id = calendar_service.create_event(@event)

        @event.update!(google_calendar_event_id: google_event_id)

        redirect_to event_path(@event),
            notice: "Event synced to Google Calendar successfully."
    rescue GoogleCalendarService::Error,
           ActiveRecord::RecordInvalid,
           ActiveRecord::RecordNotUnique
        redirect_to event_path(@event),
            alert: "Unable to sync this event to Google Calendar. Please try again."
    end
end
