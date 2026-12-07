class GoogleCalendarConnection < ApplicationRecord
    belongs_to :user

    encrypts :access_token
    encrypts :refresh_token
    encrypts :channel_token

    validates :user_id, uniqueness: true
    validates :google_account_email,
        :access_token,
        :refresh_token,
        :token_expires_at,
        presence: true

    def expired?
        token_expires_at <= Time.current
    end
end
