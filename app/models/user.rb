class User < ApplicationRecord
    devise :database_authenticatable,
        :registerable,
        :validatable,
        :omniauthable,
        omniauth_providers: [:google_oauth2, :github]

    validate :password_byte_length

    def self.find_or_create_from_omniauth(auth)
        unless valid_oauth_identity?(auth)
            raise ArgumentError, "Invalid OAuth identity"
        end

        existing_user = find_by(
            provider: auth.provider,
            uid: auth.uid
        )

        return existing_user if existing_user

        create_from_omniauth(auth)
    end

    def self.create_from_omniauth(auth)
        unless valid_oauth_identity?(auth)
            raise ArgumentError, "Invalid OAuth identity"
        end

        create!(
            email: auth.info.email,
            provider: auth.provider,
            uid: auth.uid,
            password: SecureRandom.hex(32)
        )
    end

    def self.valid_oauth_identity?(auth)
        auth.present? &&
            omniauth_providers.map(&:to_s).include?(auth.provider) &&
            auth.uid.present? && auth.info&.email.present?
    end

    private_class_method :valid_oauth_identity?

    private

    def password_byte_length
        if password.present? && password.bytesize > 72
            errors.add(:password, "is too long (maximum is 72 bytes)")
        end
    end
end