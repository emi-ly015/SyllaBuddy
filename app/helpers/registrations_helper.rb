module RegistrationsHelper
    def registration_error_message(error)
        if error.attribute == :email && error.type == :taken
            "An account with this email already exists"
        elsif error.attribute == :password && error.type == :too_short
            "Password is too short. Minimum length is #{error.options[:count]} characters."
        else
            error.full_message
        end
    end
end
