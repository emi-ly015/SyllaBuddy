class TimetablesController < ApplicationController
    before_action :authenticate_user!

    def show
        @user = User.find(params[:user_id])

        if @user == current_user || current_user.friends_with?(@user)
            @events = @user.events.where(event_time: Time.current.all_week).order(:event_time)
        else
            redirect_to friends_path, alert: "You must be friends to view this timetable."
        end
    end
end
