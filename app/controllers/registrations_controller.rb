class RegistrationsController < Devise::RegistrationsController
    protected

    def after_sign_up_path_for(resource)
        root_path
    end

    def sign_up(resource_name, resource)
        # session integration will be implemented separately
    end
end