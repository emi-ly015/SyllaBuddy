class User < ApplicationRecord
    has_secure_password

    validates :email,
        presence: true,
        uniqueness: { case_sensitive: false },
        format: { with: URI::MailTo::EMAIL_REGEXP }
    
    validates :password, length: { minimum: 8 }, allow_blank: true

    validates :password, presence: true, unless: -> { password.nil? }
end