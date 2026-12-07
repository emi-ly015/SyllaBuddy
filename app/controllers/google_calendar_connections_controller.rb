class GoogleCalendarConnectionsController < ApplicationController
    before_action :authenticate_user!

    def new
        @connection = current_user.google_calendar_connection
    end

    def show
        @connection = current_user.google_calendar_connection

        unless @connection
            redirect_to new_google_calendar_connection_path
        end
    end

    def create
        return redirect_already_connected if current_user.google_calendar_connection.present?

        redirect_to oauth_service.authorization_url(state: generate_oauth_state),
            allow_other_host: true
    rescue GoogleCalendarOauthService::Error
        redirect_connection_failure
    end

    def callback
        unless valid_oauth_state?
            redirect_to new_google_calendar_connection_path,
                alert: "Invalid Google Calendar authorization request."
            return
        end

        if params[:error] == "access_denied"
            redirect_to new_google_calendar_connection_path,
                alert: "Permission to access Google Calendar was denied."
            return
        end

        unless valid_authorization_response?
            redirect_to new_google_calendar_connection_path,
                alert: "Google Calendar authorization failed."
            return
        end

        return redirect_already_connected if current_user.google_calendar_connection.present?

        credentials = oauth_service.exchange_code(code: params[:code])
        connection = current_user.create_google_calendar_connection!(credentials)

RenewGoogleCalendarChannelsJob.perform_later(connection)

        redirect_to google_calendar_connection_path,
            notice: "Google Calendar connected successfully."
    rescue GoogleCalendarOauthService::Error, ActiveRecord::RecordInvalid,
            ActiveRecord::RecordNotUnique
        redirect_connection_failure
    end

    private
    def valid_oauth_state?
        expected_state = session.delete(:google_calendar_oauth_state)
        expected_user_id = session.delete(:google_calendar_oauth_user_id)
        received_state = params[:state]

        return false unless expected_state.present?
        return false unless received_state.is_a?(String)
        return false unless received_state.present?
        return false unless expected_user_id == current_user.id

        ActiveSupport::SecurityUtils.secure_compare(expected_state, received_state)
    end

    def oauth_service
        GoogleCalendarOauthService.new(
            client_id: ENV.fetch(
                "GOOGLE_CLIENT_ID",
                Rails.env.test? ? "test-google-client-id" : nil
            ), client_secret: ENV.fetch(
                "GOOGLE_CLIENT_SECRET",
                Rails.env.test? ? "test-google-client-secret" : nil
            ), redirect_uri: google_calendar_callback_url
        )
    end

    def redirect_already_connected
        redirect_to google_calendar_connection_path,
            notice: "Your Google Calendar account is already connected."
    end

    def redirect_connection_failure
        redirect_to new_google_calendar_connection_path,
            alert: "Unable to connect Google Calendar. Please try again."
    end

    def generate_oauth_state
        state = SecureRandom.hex(32)

        session[:google_calendar_oauth_state] = state
        session[:google_calendar_oauth_user_id] = current_user.id

        state
    end

    def valid_authorization_response?
        params[:error].blank? && params[:code].is_a?(String) && params[:code].present?
    end
end
