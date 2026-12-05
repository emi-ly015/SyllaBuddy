class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    PROVIDER_NAMES = {"google_oauth2" => "Google", "github" => "GitHub"}.freeze

    def google_oauth2
        authenticate_with_oauth("google_oauth2")
    end

    def github
        authenticate_with_oauth("github")
    end

    def failure
        redirect_with_registration_failure(failed_provider_name)
    end

    private

    def authenticate_with_oauth(expected_provider)
        provider_name = PROVIDER_NAMES.fetch(expected_provider)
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

        PROVIDER_NAMES.fetch(strategy&.name.to_s, "OAuth")
    end

    def redirect_with_registration_failure(provider_name)
        redirect_to new_user_registration_path,
            alert: "Account registration with #{provider_name} failed"
    end
end