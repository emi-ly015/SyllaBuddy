class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    def google_oauth2
        register_with_oauth("Google")
    end

    def github
        register_with_oauth("GitHub")
    end

    def failure
        redirect_with_registration_failure(failed_provider_name)
    end

    private

    def register_with_oauth(provider_name)
        auth = request.env["omniauth.auth"]

        unless Rails.env.test?
            redirect_to new_user_registration_path,
                alert: "OAuth registration is not yet available"
            return
        end

        user = User.find_or_create_from_omniauth(auth)

        success_message = if user.previously_new_record?
            "Account registered successfully with #{provider_name}"
        else
            "Signed in successfully with #{provider_name}"
        end

        sign_in(:user, user)

        redirect_to root_path, notice: success_message

    rescue ActiveRecord::RecordInvalid,
           ActiveRecord::RecordNotUnique,
           ArgumentError
        redirect_with_registration_failure(provider_name)
    end

    def failed_provider_name
        strategy = request.env["omniauth.error.strategy"]

        case strategy&.name.to_s
            when "google_oauth2"
                "Google"
            when "github"
                "GitHub"
            else
                "OAuth"
            end
    end

    def redirect_with_registration_failure(provider_name)
        redirect_to new_user_registration_path,
            alert: "Account registration with #{provider_name} failed"
    end
end