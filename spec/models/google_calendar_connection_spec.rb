require 'rails_helper'

RSpec.describe 'GoogleCalendarConnection', type: :model do
    include ActiveSupport::Testing::TimeHelpers
    let(:described_class) { GoogleCalendarConnection }
    
    let(:user) do
        User.create!(
            email: "student@nyu.edu",
            password: "password123"
        )
    end

    let(:valid_attributes) do
        {
            user: user,
            google_account_email: "student@gmail.com",
            access_token: "test_access_token",
            refresh_token: "test_refresh_token",
            token_expires_at: 1.hour.from_now
        }
    end

    subject(:connection) do
        described_class.new(valid_attributes)
    end

    describe "validations" do
        it 'is valid with all required attributes' do
            expect(connection).to be_valid
        end

        it 'requires a user' do
            connection.user = nil

            expect(connection).not_to be_valid
            expect(connection.errors[:user]).to be_present
        end

        it 'requires a Google account email' do
            connection.google_account_email = nil

            expect(connection).not_to be_valid
            expect(connection.errors[:google_account_email]).to be_present
        end

        it 'requires an access token' do
            connection.access_token = nil

            expect(connection).not_to be_valid
            expect(connection.errors[:access_token]).to be_present
        end

        it 'requires a refresh token' do
            connection.refresh_token = nil

            expect(connection).not_to be_valid
            expect(connection.errors[:refresh_token]).to be_present
        end

        it 'requires a token expiration time' do
            connection.token_expires_at = nil

            expect(connection).not_to be_valid
            expect(connection.errors[:token_expires_at]).to be_present
        end

        it 'does not require a sync token before synchronization' do
            connection.sync_token = nil
            
            expect(connection).to be_valid
        end

        it 'prevents duplicate connections for the same user' do
            connection.save!

            duplicate = described_class.new(valid_attributes)

            expect(duplicate).not_to be_valid
            expect(duplicate.errors[:user_id]).to be_present
        end
    end

    describe 'associations' do
        it 'belongs to a user' do
            connection.save!

            expect(connection.reload.user).to eq(user)
        end
    end

    describe 'database constraints' do
        it 'enforces one connection per user at the database level' do
            connection.save!

            duplicate = described_class.new(valid_attributes)

            expect {
                duplicate.save!(validate: false)
            }.to raise_error(ActiveRecord::RecordNotUnique)
        end
    end

    describe 'credential encryption' do
        it 'encrypts the access token in the database' do
            connection.save!

            stored_token = described_class.connection.select_value(
                "SELECT access_token FROM google_calendar_connections WHERE id = #{connection.id}"
            )
            expect(stored_token).to be_present
            expect(stored_token).not_to include('test_access_token')
            expect(connection.reload.access_token).to eq('test_access_token')
        end

        it 'encrypts the refresh token in the database' do
            connection.save!

            stored_token = described_class.connection.select_value(
                "SELECT refresh_token FROM google_calendar_connections WHERE id = #{connection.id}"
            )

            expect(stored_token).to be_present
            expect(stored_token).not_to include('test_refresh_token')
            expect(connection.reload.refresh_token).to eq('test_refresh_token')
        end
    end

    describe '#expired?' do
        it 'returns false when the access token has not expired' do
            connection.token_expires_at = 1.hour.from_now

            expect(connection.expired?).to be false
        end

        it 'returns true when the access token has expired' do
            connection.token_expires_at = 1.hour.ago

            expect(connection.expired?).to be true
        end

        it 'returns true when the access token expires at the current time' do
            freeze_time do
                connection.token_expires_at = Time.current

                expect(connection.expired?).to be true
            end
        end
    end
end