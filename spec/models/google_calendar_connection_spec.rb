require "rails_helper"

RSpec.describe GoogleCalendarConnection, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) do
    User.create!(email: "student@nyu.edu", password: "password123")
  end

  let(:connection) do
    described_class.new(user: user, google_account_email: "student@gmail.com", access_token: "test_access_token",
      refresh_token: "test_refresh_token", token_expires_at: 1.hour.from_now)
  end

  it "belongs to a user and is valid before synchronization" do
    expect(connection).to be_valid

    connection.save!

    expect(connection.reload.user).to eq(user)
    expect(connection.sync_token).to be_nil
  end

  it "requires all connection attributes" do
    attributes = [ :user, :google_account_email, :access_token, :refresh_token, :token_expires_at ]

    attributes.each do |attribute|
      original_value = connection.public_send(attribute)
      connection[attribute] = nil unless attribute == :user
      connection.user = nil if attribute == :user

      expect(connection).not_to be_valid
      expect(connection.errors[attribute]).to be_present
      connection.public_send("#{attribute}=", original_value)
    end
  end

  it "prevents duplicate connections for the same user" do
    connection.save!

    duplicate = connection.dup

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to be_present
    expect do
      duplicate.save!(validate: false)
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "encrypts credentials in the database" do
    connection.channel_token = "test_channel_token"
    connection.save!

    stored = described_class.connection.select_one("SELECT access_token, refresh_token, channel_token " \
      "FROM google_calendar_connections WHERE id = #{connection.id}")

    expect(stored["access_token"]).to be_present
    expect(stored["refresh_token"]).to be_present
    expect(stored["channel_token"]).to be_present
    expect(stored["access_token"]).not_to include("test_access_token")
    expect(stored["refresh_token"]).not_to include("test_refresh_token")
    expect(stored["channel_token"]).not_to include("test_channel_token")
    connection.reload
    expect(connection.access_token).to eq("test_access_token")
    expect(connection.refresh_token).to eq("test_refresh_token")
    expect(connection.channel_token).to eq("test_channel_token")
  end

  it "identifies expired access tokens" do
    freeze_time do
      connection.token_expires_at = 1.hour.from_now
      expect(connection.expired?).to be false

      connection.token_expires_at = 1.hour.ago
      expect(connection.expired?).to be true

      connection.token_expires_at = Time.current
      expect(connection.expired?).to be true
    end
  end
end
