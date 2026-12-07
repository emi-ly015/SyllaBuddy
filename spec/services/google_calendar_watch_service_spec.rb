require 'rails_helper'
require 'google/apis/calendar_v3'

RSpec.describe 'GoogleCalendarWatchService' do
    let(:user) do
        User.create!(
            email: 'calendar-student@nyu.edu',
            password: 'password123'
        )
    end

    let(:connection) do
        GoogleCalendarConnection.create!(
            user: user,
            google_account_email: 'student@gmail.com',
            access_token: 'fake_access_token',
            refresh_token: 'fake_refresh_token',
            token_expires_at: 1.hour.from_now
        )
    end

    let(:oauth_service) do
        instance_double(GoogleCalendarOauthService)
    end

    let(:authorization) do
        double('Google Calendar authorization')
    end

    let(:calendar_client) do
        double(
            'Google Calendar API client',
            authorization: authorization
        )
    end

    let(:webhook_url) do
        'https://example.com/google_calendar/webhook'
    end

    let(:expiration) do
        1.day.from_now.change(usec: 0)
    end

    let(:service) do
        GoogleCalendarWatchService.new(
            connection: connection,
            oauth_service: oauth_service,
            calendar_client: calendar_client,
            webhook_url: webhook_url
        )
    end

    before do
        allow(oauth_service).to receive(:refresh_access_token)
            .with(connection)
            .and_return('fake_access_token')

        allow(authorization).to receive(:access_token=)

        allow(calendar_client).to receive(:watch_event) do |calendar_id, channel|
            Google::Apis::CalendarV3::Channel.new(
                id: channel.id,
                resource_id: 'test_resource_id',
                expiration: expiration.to_i * 1000
            )
        end
    end

    describe '#register_channel' do
        it 'obtains a valid access token' do
            expect(oauth_service).to receive(:refresh_access_token)
                .with(connection)
                .and_return('fake_access_token')

            service.register_channel
        end

        it 'authorizes the Google Calendar client' do
            expect(authorization).to receive(:access_token=).with('fake_access_token')

            service.register_channel
        end

        it 'registers a channel for the primary calendar' do
            service.register_channel

            expect(calendar_client).to have_received(:watch_event)
                .with('primary', anything)
        end

        it 'registers a webhook notification channel' do
            service.register_channel

            expect(calendar_client).to have_received(:watch_event) do |calendar_id, channel|
                expect(channel.type).to eq('web_hook')
                expect(channel.address).to eq(webhook_url)
            end
        end

        it 'generates a notification channel identifier' do
            service.register_channel

            expect(connection.reload.channel_id).to be_present
        end

        it 'generates a secret channel token' do
            service.register_channel

            expect(calendar_client).to have_received(:watch_event) do |calendar_id, channel|
                expect(channel.token).to be_present
                expect(connection.reload.channel_token).to eq(channel.token)
            end
        end

        it 'stores the watched resource identifier' do
            service.register_channel

            expect(connection.reload.resource_id).to eq('test_resource_id')
        end

        it 'stores the notification channel expiration' do
            service.register_channel

            expect(connection.reload.channel_expires_at).to eq(expiration)
        end

        it 'does not overwrite the synchronization token' do
            connection.update!(
                sync_token: 'existing_sync_token'
            )

            service.register_channel

            expect(connection.reload.sync_token).to eq('existing_sync_token')
        end

        it 'handles Google Calendar API failures' do
            allow(calendar_client).to receive(:watch_event)
                .and_raise(
                    Google::Apis::ClientError.new(
                        'Forbidden',
                        status_code: 403
                    )
                )

            expect do
                service.register_channel
            end.to raise_error(GoogleCalendarWatchService::Error)
        end

        it 'does not register a channel when authorization fails' do
            allow(oauth_service).to receive(:refresh_access_token)
                .and_raise(GoogleCalendarOauthService::Error)

            expect(calendar_client).not_to receive(:watch_event)

            expect do
                service.register_channel
            end.to raise_error(GoogleCalendarWatchService::Error)
        end

        it 'preserves existing channel metadata when registration fails' do
            connection.update!(
                channel_id: 'existing_channel',
                resource_id: 'existing_resource',
                channel_token: 'existing_token',
                channel_expires_at: 1.hour.from_now
            )

            original_attributes = connection.reload.attributes

            allow(calendar_client).to receive(:watch_event).and_raise(Timeout::Error)

            expect do
                service.register_channel
            end.to raise_error(GoogleCalendarWatchService::Error)

            expect(connection.reload.attributes).to eq(original_attributes)
        end
    end
end
