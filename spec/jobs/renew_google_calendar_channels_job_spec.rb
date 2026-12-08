require 'rails_helper'

RSpec.describe 'RenewGoogleCalendarChannelsJob', type: :job do
    let(:user) do
        User.create!(
            email: 'calendar-student@nyu.edu',
            password: 'password123'
        )
    end

    let!(:connection) do
        GoogleCalendarConnection.create!(
            user: user,
            google_account_email: 'student@gmail.com',
            access_token: 'fake_access_token',
            refresh_token: 'fake_refresh_token',
            token_expires_at: 1.hour.from_now
        )
    end

    let(:watch_service) do
        double('GoogleCalendarWatchService')
    end

    before do
        allow(watch_service).to receive(:register_channel)
    end

    describe '#perform' do
        it 'registers a channel for a newly connected account' do
            expect(GoogleCalendarWatchService).to receive(:new)
                .with(connection: connection)
                .and_return(watch_service)

            expect(watch_service).to receive(:register_channel)

            RenewGoogleCalendarChannelsJob.perform_now(connection)
        end

        it 'registers channels for accounts without subscriptions' do
            expect(GoogleCalendarWatchService).to receive(:new)
                .with(connection: connection)
                .and_return(watch_service)
            expect(watch_service).to receive(:register_channel)

            RenewGoogleCalendarChannelsJob.perform_now
        end

        it 'renews expired notification channels' do
            connection.update!(
                channel_id: 'expired_channel',
                resource_id: 'test_resource',
                channel_token: 'test_token',
                channel_expires_at: 1.minute.ago
            )

            expect(GoogleCalendarWatchService).to receive(:new)
                .with(connection: connection)
                .and_return(watch_service)
            expect(watch_service).to receive(:register_channel)

            RenewGoogleCalendarChannelsJob.perform_now
        end

        it 'renews notification channels approaching expiration' do
            connection.update!(
                channel_id: 'expiring_channel',
                resource_id: 'test_resource',
                channel_token: 'test_token',
                channel_expires_at: 30.minutes.from_now
            )

            expect(GoogleCalendarWatchService).to receive(:new)
                .with(connection: connection)
                .and_return(watch_service)
            expect(watch_service).to receive(:register_channel)

            RenewGoogleCalendarChannelsJob.perform_now
        end

        it 'does not renew or synchronize channels that remain valid' do
            connection.update!(channel_id: 'valid_channel', resource_id: 'test_resource',
                channel_token: 'test_token', channel_expires_at: 1.day.from_now)

            expect(GoogleCalendarWatchService).not_to receive(:new)
            expect(SyncGoogleCalendarChangesJob).not_to receive(:perform_later)

            RenewGoogleCalendarChannelsJob.perform_now
        end

        it 'continues processing accounts when one registration fails' do
            other_user = User.create!(
                email: 'other-student@nyu.edu',
                password: 'password123'
            )

            other_connection = GoogleCalendarConnection.create!(
                user: other_user,
                google_account_email: 'other@gmail.com',
                access_token: 'other_access_token',
                refresh_token: 'other_refresh_token',
                token_expires_at: 1.hour.from_now
            )

            failing_service = double('Failing watch service')

            allow(GoogleCalendarWatchService).to receive(:new)
                .with(connection: connection)
                .and_return(failing_service)
            allow(failing_service).to receive(:register_channel)
                .and_raise(GoogleCalendarWatchService::Error)

            expect(GoogleCalendarWatchService).to receive(:new)
                .with(connection: other_connection)
                .and_return(watch_service)
            expect(watch_service).to receive(:register_channel)

            RenewGoogleCalendarChannelsJob.perform_now
        end
    end
end
