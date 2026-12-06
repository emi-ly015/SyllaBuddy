class TimetablesController < ApplicationController
    before_action :authenticate_user!
    before_action :set_user
    before_action :require_timetable_access

    def show
        @date = parse_date(params[:date])
        @events = @user.events.where(event_time: @date.in_time_zone.all_week).order(:event_time)
    end

    private

    def set_user
        @user = User.find(params[:user_id])
    end

    def require_timetable_access
        return if current_user.can_view_timetable_of?(@user)

        redirect_to friends_path, alert: "You must be friends to view this timetable."
    end
    
    def parse_date(value)
        value.present? ? Date.parse(value) : Date.current
    rescue ArgumentError
        Date.current
    end
end
