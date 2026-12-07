class UsersController < ApplicationController
    before_action :authenticate_user!

    def show
        @user = User.find(params[:id])
    end

    def edit
        @user = User.find(params[:id])
        return head :forbidden unless @user == current_user
    end

    def update
        @user = User.find(params[:id])
        return head :forbidden unless @user == current_user

        @user.assign_attributes(profile_params)

        if @user.save(context: :profile_update)
            redirect_to user_path(@user), notice: "Profile updated successfully"
        else
            render :edit, status: 422
        end
    end

    private

    def profile_params
        params.require(:user).permit(:school, :major, :academic_year)
    end
end