class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    def google_oauth2
        register_with_oauth("Google")
    end

    def github
        register_with_oauth("GitHub")
    end

    private

    def register_with_oauth(provider_name)
        auth = request.env["omniauth.auth"]

        unless Rails.env.test?
            redirect_to new_user_registration_path,
                alert: "OAuth registration is not yet available"
            return
        end

        user = User.create_from_omniauth(auth)
        sign_in(:user, user)

        redirect_to root_path,
            notice: "Account registered successfully with #{provider_name}"
            
    rescue ActiveRecord::RecordInvalid,
           ActiveRecord::RecordNotUnique,
           ArgumentError
        redirect_to new_user_registration_path,
            alert: "Account registration with #{provider_name} failed"
    end
end