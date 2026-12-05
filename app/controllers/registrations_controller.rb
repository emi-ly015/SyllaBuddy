class RegistrationsController < Devise::RegistrationsController
    def create
        super
    rescue ActiveRecord::RecordNotUnique
        resource.errors.add(:email, :taken)

        clean_up_passwords(resource)
        set_minimum_password_length

        render :new, status: :unprocessable_content
    end

    protected

    def after_sign_up_path_for(_resource)
        root_path
    end
end