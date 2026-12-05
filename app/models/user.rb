class User < ApplicationRecord
    devise :database_authenticatable,
        :registerable,
        :validatable,
        :omniauthable,
        omniauth_providers: [:google_oauth2, :github]

    validate :password_byte_length

    def self.find_or_create_from_omniauth(auth)
        validate_oauth_identity!(auth)

        find_by(
            provider: auth.provider,
            uid: auth.uid
        ) || persist_oauth_user!(auth)
    end

    def self.create_from_omniauth(auth)
        validate_oauth_identity!(auth)

        persist_oauth_user!(auth)
    end

    def self.validate_oauth_identity!(auth)
        unless valid_oauth_identity?(auth)
            raise ArgumentError, "Invalid OAuth identity"
        end
    end

    def self.valid_oauth_identity?(auth)
        auth.present? &&
            omniauth_providers.map(&:to_s).include?(auth.provider) &&
            auth.uid.present? && auth.info&.email.present?
    end

    def self.persist_oauth_user!(auth)
        create!(
            email: auth.info.email,
            provider: auth.provider,
            uid: auth.uid,
            password: SecureRandom.hex(32)
        )
    end

    private_class_method :validate_oauth_identity!,
        :valid_oauth_identity?,
        :persist_oauth_user!

    private

    def password_byte_length
        if password.present? && password.bytesize > 72
            errors.add(:password, "is too long (maximum is 72 bytes)")
        end
    end
end