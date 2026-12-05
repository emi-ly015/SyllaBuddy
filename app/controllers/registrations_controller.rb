class RegistrationsController < Devise::RegistrationsController
    protected

    def after_sign_up_path_for(_resource)
        root_path
    end

    def sign_up(_resource_name, _resource)
        # temporarily defer automatic sign in until session integration
    end
end