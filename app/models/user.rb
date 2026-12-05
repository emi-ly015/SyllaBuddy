class User < ApplicationRecord
    devise :database_authenticatable, :registerable, :validatable

    validate :password_byte_length

    private

    def password_byte_length
        if password.present? && password.bytesize > 72
            errors.add(:password, "is too long (maximum is 72 bytes)")
        end
    end
end