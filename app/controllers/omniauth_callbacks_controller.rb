class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    def google_oauth2
        authenticate_with_oauth("Google", "google_oauth2")
    end

    def github
        authenticate_with_oauth("GitHub", "github")
    end

    def failure
        redirect_with_registration_failure(failed_provider_name)
    end

    private

    def authenticate_with_oauth(provider_name, expected_provider)
        auth = request.env["omniauth.auth"]

        unless Rails.env.test?
            redirect_to new_user_registration_path,
                alert: "OAuth registration is not yet available"
            return
        end

        unless auth&.provider == expected_provider
            raise ArgumentError, "Invalid OAuth identity"
        end
        
        user = User.find_or_create_from_omniauth(auth)
        success_message = oauth_success_message(user, provider_name)

        sign_in(:user, user)

        redirect_to root_path, notice: success_message

    rescue ActiveRecord::RecordInvalid,
           ActiveRecord::RecordNotUnique,
           ArgumentError
        redirect_with_registration_failure(provider_name)
    end

    def oauth_success_message(user, provider_name)
        if user.previously_new_record?
            "Account registered successfully with #{provider_name}"
        else
            "Signed in successfully with #{provider_name}"
        end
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