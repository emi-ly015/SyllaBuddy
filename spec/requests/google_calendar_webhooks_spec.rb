require 'rails_helper'

RSpec.describe 'Google Calendar webhooks', type: :request do
    include ActiveJob::TestHelper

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
            token_expires_at: 1.hour.from_now,
            channel_id: 'test_channel_id',
            resource_id: 'test_resource_id',
            channel_token: 'test_channel_token',
            channel_expires_at: 1.day.from_now
        )
    end

    let(:headers) do
        {
            'X-Goog-Channel-ID' => connection.channel_id,
            'X-Goog-Resource-ID' => connection.resource_id,
            'X-Goog-Channel-Token' => connection.channel_token,
            'X-Goog-Resource-State' => 'exists'
        }
    end

    describe 'POST /google_calendar/webhook' do
        it 'accepts a valid notification without a signed-in user' do
            post '/google_calendar/webhook', headers: headers

            expect(response).to have_http_status(:ok)
        end

        it 'enqueues synchronization for the connected account' do
            expect do
                post '/google_calendar/webhook', headers: headers
            end.to have_enqueued_job(SyncGoogleCalendarChangesJob).with(connection)
        end

        it 'rejects an unknown notification channel' do
            headers['X-Goog-Channel-ID'] = 'unknown_channel'

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:forbidden)
        end

        it 'rejects an incorrect channel token' do
            headers['X-Goog-Channel-Token'] = 'incorrect_token'

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:forbidden)
        end

        it 'rejects an incorrect resource identifier' do
            headers['X-Goog-Resource-ID'] = 'incorrect_resource'

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:forbidden)
        end

        it 'rejects a notification without a channel token' do
            headers.delete('X-Goog-Channel-Token')

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:forbidden)
        end

        it 'rejects notifications from expired channels' do
            connection.update!(channel_expires_at: 1.minute.ago)

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:forbidden)
        end

        it 'acknowledges the initial synchronization notification' do
            headers['X-Goog-Resource-State'] = 'sync'

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:ok)
        end

        it 'does not synchronize unsupported notification states' do
            headers['X-Goog-Resource-State'] = 'unsupported'

            expect do
                post '/google_calendar/webhook', headers: headers
            end.not_to have_enqueued_job(SyncGoogleCalendarChangesJob)

            expect(response).to have_http_status(:ok)
        end
    end
end
