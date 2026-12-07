class CalendarSyncsController < ApplicationController
    before_action :authenticate_user!

    def create
        @event = current_user.events.find(params[:event_id])
        unless @event.confirmed?
            redirect_to event_path(@event),
                alert: 'Only confirmed events can be synced to Google Calendar.'
            return
        end

        connection = current_user.google_calendar_connection
        unless connection
            redirect_to new_google_calendar_connection_path,
                alert: 'A Google Calendar account has not been connected. Would you like to connect your account?'
            return
        end

        if @event.google_calendar_synced?
            redirect_to event_path(@event),
                notice:  'This event has already been synced to Google Calendar.'
            return
        end
        calendar_service = GoogleCalendarService.new(connection: connection)

        google_event_id = calendar_service.create_event(@event)

        @event.update!(google_calendar_event_id: google_event_id)

        redirect_to event_path(@event), notice: 'Event synced to Google Calendar successfully.'
        rescue GoogleCalendarService::Error,
            ActiveRecord::RecordInvalid,
            ActiveRecord::RecordNotUnique
        redirect_to event_path(@event),
            alert: 'Unable to sync this event to Google Calendar. Please try again.'
    end
end