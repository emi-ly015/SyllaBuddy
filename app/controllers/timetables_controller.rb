class TimetablesController < ApplicationController
    before_action :authenticate_user!
    before_action :set_user
    before_action :require_timetable_access

    def show
        @events = @user.events.this_week.order(:event_time)
    end

    private

    def set_user
        @user = User.find(params[:user_id])
    end

    def require_timetable_access
        return if current_user.can_view_timetable_of?(@user)

        redirect_to friends_path, alert: "You must be friends to view this timetable."
    end
end
