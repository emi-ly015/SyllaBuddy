class UsersController < ApplicationController
    before_action :authenticate_user!
    before_action :set_user, only: [ :show, :edit, :update ]
    before_action :authorize_profile_owner!, only: [ :edit, :update ]

    def show
    end

    def edit
    end

    def update
        @user.assign_attributes(profile_params)

        if @user.save(context: :profile_update)
            redirect_to user_path(@user), notice: "Profile updated successfully"
        else
            render :edit, status: 422
        end
    end

    private

    def set_user
        @user = User.find(params[:id])
    end

    def authorize_profile_owner!
        head :forbidden unless @user == current_user
    end

    def profile_params
        params.require(:user).permit(:school, :major, :academic_year)
    end
end
