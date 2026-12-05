class User < ApplicationRecord
    devise :database_authenticatable,
        :registerable,
        :validatable,
        :omniauthable,
        omniauth_providers: [:google_oauth2, :github]

    validate :password_byte_length

    def self.create_from_omniauth(auth)
        unless auth.present? &&
               omniauth_providers.map(&:to_s).include?(auth.provider) &&
               auth.uid.present? && auth.info&.email.present?
            raise ArgumentError, "Invalid OAuth identity"
        end

        create!(
            email: auth.info.email,
            provider: auth.provider,
            uid: auth.uid,
            password: SecureRandom.hex(32)
        )
    end

    private

    def password_byte_length
        if password.present? && password.bytesize > 72
            errors.add(:password, "is too long (maximum is 72 bytes)")
        end
    end
end