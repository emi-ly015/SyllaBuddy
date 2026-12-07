require 'rails_helper'
require 'google/apis/calendar_v3'

RSpec.describe 'GoogleCalendarService' do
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

    let(:start_time) do
        Time.zone.local(2026, 12, 21, 10, 30)
    end

    let(:end_time) do
        Time.zone.local(2026, 12, 21, 11, 30)
    end

    let(:event) do
        double(
            'Event',
            id: 123,
            user_id: user.id,
            event_name: 'Software Engineering Exam',
            event_time: start_time,
            end_time: end_time,
            location: '2 MTC'
        )
    end

    let(:oauth_service) do
        instance_double(GoogleCalendarOauthService)
    end

    let(:authorization) do
        double('Google Calendar authorization')
    end

    let(:calendar_client) do
        double('Google Calendar API client', authorization: authorization)
    end

    let(:remote_event) do
        double('Google Calendar event', id: 'google_event_123')
    end

    let(:service) do
        GoogleCalendarService.new(
            connection: connection,
            oauth_service: oauth_service,
            calendar_client: calendar_client
        )
    end

    before do
        allow(oauth_service).to receive(:refresh_access_token)
            .with(connection)
            .and_return('fake_access_token')

        allow(authorization).to receive(:access_token=)

        allow(calendar_client).to receive(:insert_event)
            .and_return(remote_event)
    end

    describe 'Google Calendar authentication' do
        it 'obtains a valid access token through the OAuth service' do
            expect(oauth_service).to receive(:refresh_access_token)
                .with(connection).and_return('fake_access_token')

            service.create_event(event)
        end

        it 'authorizes the calendar client with the access token' do
            expect(authorization).to receive(:access_token=).with('fake_access_token')

            service.create_event(event)
        end

        it 'uses the refreshed access token when credentials expire' do
            connection.update!(token_expires_at: 1.minute.ago)

            allow(oauth_service).to receive(:refresh_access_token)
                .with(connection).and_return('refreshed_access_token')

            expect(authorization).to receive(:access_token=).with('refreshed_access_token')

            service.create_event(event)
        end
    end

    describe '#create_event' do
        it 'creates an event in the primary Google Calendar' do
            expect(calendar_client).to receive(:insert_event)
                .with('primary', anything)
                .and_return(remote_event)

            service.create_event(event)
        end

        it 'sends the correct event name' do
            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.summary).to eq(event.event_name)

                remote_event
            end

            service.create_event(event)
        end

        it 'sends the correct event start time' do
            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.start.date_time.to_time)
                    .to eq(start_time.to_time)

                remote_event
            end

            service.create_event(event)
        end

        it 'sends the correct event end time' do
            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.end.date_time.to_time)
                    .to eq(end_time.to_time)

                remote_event
            end

            service.create_event(event)
        end

        it 'sends the correct event location' do
            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.location).to eq(event.location)

                remote_event
            end

            service.create_event(event)
        end

        it 'allows an event without a location' do
            allow(event).to receive(:location).and_return(nil)

            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.location).to be_blank

                remote_event
            end

            service.create_event(event)
        end

        it 'returns the corresponding Google Calendar event ID' do
            expect(service.create_event(event))
                .to eq('google_event_123')
        end
    end

    describe 'duplicate prevention' do
        it 'assigns an identifier to the event before sending it to Google' do
            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(google_event.id).to be_present

                remote_event
            end

            service.create_event(event)
        end

        it 'uses the same identifier when retrying the same event' do
            identifiers = []

            allow(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                identifiers << google_event.id

                remote_event
            end

            service.create_event(event)
            service.create_event(event)

            expect(identifiers.size).to eq(2)
            expect(identifiers.first).to be_present
            expect(identifiers.first).to eq(identifiers.last)
        end

        it 'uses different identifiers for different events' do
            identifiers = []

            another_event = double(
                'Another event',
                id: 456,
                user_id: user.id,
                event_name: 'Another Exam',
                event_time: start_time,
                end_time: end_time,
                location: '2 MTC'
            )

            allow(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                identifiers << google_event.id

                remote_event
            end

            service.create_event(event)
            service.create_event(another_event)

            expect(identifiers.size).to eq(2)
            expect(identifiers).to all(be_present)
            expect(identifiers.uniq.size).to eq(2)
        end

        it 'recovers an existing Google Calendar event after an identifier conflict' do
            allow(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                @attempted_identifier = google_event.id

                raise Google::Apis::ClientError.new('Event already exists', status_code: 409)
            end

            expect(calendar_client).to receive(:get_event) do |calendar_id, event_id|
                expect(calendar_id).to eq('primary')
                expect(event_id).to eq(@attempted_identifier)

                double('Existing Google Calendar event', id: event_id)
            end

            expect(service.create_event(event)).to eq(@attempted_identifier)
        end
    end

    describe 'error handling' do
        it 'handles an OAuth access token failure' do
            allow(oauth_service).to receive(:refresh_access_token)
                .with(connection)
                .and_raise(
                    GoogleCalendarOauthService::Error,
                    'Unable to refresh access token'
                )

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'does not create an event when authorization fails' do
            allow(oauth_service).to receive(:refresh_access_token)
                .with(connection)
                .and_raise(
                    GoogleCalendarOauthService::Error,
                    'Unable to refresh access token'
                )

            expect(calendar_client).not_to receive(:insert_event)

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'handles a connection timeout from Google Calendar' do
            allow(calendar_client).to receive(:insert_event)
                .and_raise(Timeout::Error)

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'rejects a response without a Google Calendar event ID' do
            allow(remote_event).to receive(:id).and_return(nil)

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'handles a rejected Google Calendar API request' do
            allow(calendar_client).to receive(:insert_event)
                .and_raise(Google::Apis::ClientError.new('Forbidden', status_code: 403))

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'rejects an event without a start time' do
            allow(event).to receive(:event_time).and_return(nil)

            expect(calendar_client).not_to receive(:insert_event)

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'uses a one-hour duration when the event has no end time' do
            allow(event).to receive(:end_time).and_return(nil)

            expect(calendar_client).to receive(:insert_event) do |calendar_id, google_event|
                expect(calendar_id).to eq('primary')
                expect(Time.iso8601(google_event.end.date_time.to_s))
                    .to eq(event.event_time + 1.hour)

                remote_event
            end

            service.create_event(event)
        end

        it 'rejects an event whose end time precedes its start time' do
            allow(event).to receive(:end_time)
                .and_return(start_time - 1.hour)

            expect(calendar_client).not_to receive(:insert_event)

            expect do
                service.create_event(event)
            end.to raise_error(GoogleCalendarService::Error)
        end
    end

    describe '#fetch_changes' do
        let(:changed_event) do
            Google::Apis::CalendarV3::Event.new(
                id: 'google_event_123',
                summary: 'Software Engineering Exam',
                start: Google::Apis::CalendarV3::EventDateTime.new(
                    date_time: (start_time + 1.hour).iso8601
                ),
                end: Google::Apis::CalendarV3::EventDateTime.new(
                    date_time: (end_time + 1.hour).iso8601
                ),
                location: '2 MTC'
            )
        end

        let(:calendar_response) do
            Google::Apis::CalendarV3::Events.new(
                items: [ changed_event ],
                next_sync_token: 'new_sync_token'
            )
        end

        before do
            allow(calendar_client).to receive(:list_events).and_return(calendar_response)
        end

        it 'obtains a valid access token before retrieving changes' do
            expect(oauth_service).to receive(:refresh_access_token)
                .with(connection)
                .and_return('fake_access_token')

            expect(authorization).to receive(:access_token=).with('fake_access_token')

            service.fetch_changes
        end

        it 'retrieves events from the primary Google Calendar' do
            expect(calendar_client).to receive(:list_events)
                .with('primary', show_deleted: true)
                .and_return(calendar_response)

            service.fetch_changes
        end

        it 'returns the retrieved Google Calendar events' do
            result = service.fetch_changes

            expect(result[:events]).to eq([ changed_event ])
        end

        it 'uses the existing sync token to retrieve incremental changes' do
            connection.update!(sync_token: 'existing_sync_token')

            expect(calendar_client).to receive(:list_events)
                .with(
                    'primary',
                    show_deleted: true,
                    sync_token: 'existing_sync_token'
                )
                .and_return(calendar_response)

            service.fetch_changes
        end

        it 'returns the next synchronization token' do
            result = service.fetch_changes

            expect(result[:next_sync_token]).to eq('new_sync_token')
        end

        it 'does not persist the next sync token before changes are processed' do
            connection.update!(sync_token: 'existing_sync_token')

            service.fetch_changes

            expect(connection.reload.sync_token).to eq('existing_sync_token')
        end

        it 'retrieves changes across multiple response pages' do
            another_event = Google::Apis::CalendarV3::Event.new(
                id: 'google_event_456',
                summary: 'Study Group'
            )

            first_page = Google::Apis::CalendarV3::Events.new(
                items: [ changed_event ],
                next_page_token: 'second_page'
            )

            second_page = Google::Apis::CalendarV3::Events.new(
                items: [ another_event ],
                next_sync_token: 'new_sync_token'
            )

            expect(calendar_client).to receive(:list_events)
                .with('primary', show_deleted: true)
                .ordered
                .and_return(first_page)

            expect(calendar_client).to receive(:list_events)
                .with(
                    'primary',
                    show_deleted: true,
                    page_token: 'second_page'
                )
                .ordered
                .and_return(second_page)

            result = service.fetch_changes

            expect(result[:events]).to eq([ changed_event, another_event ])
            expect(result[:next_sync_token]).to eq('new_sync_token')
        end

        it 'returns an empty collection when no changes are available' do
            allow(calendar_client).to receive(:list_events)
                .and_return(
                    Google::Apis::CalendarV3::Events.new(
                        items: [],
                        next_sync_token: 'new_sync_token'
                    )
                )

            result = service.fetch_changes

            expect(result[:events]).to be_empty
            expect(result[:next_sync_token]).to eq('new_sync_token')
        end

        it 'performs a full synchronization when the sync token expires' do
            connection.update!(sync_token: 'expired_sync_token')

            expect(calendar_client).to receive(:list_events)
                .with(
                    'primary',
                    show_deleted: true,
                    sync_token: 'expired_sync_token'
                )
                .ordered
                .and_raise(
                    Google::Apis::ClientError.new(
                        'Sync token expired',
                        status_code: 410
                    )
                )

            expect(calendar_client).to receive(:list_events)
                .with('primary', show_deleted: true)
                .ordered
                .and_return(calendar_response)

            result = service.fetch_changes

            expect(result[:events]).to eq([ changed_event ])
            expect(result[:next_sync_token]).to eq('new_sync_token')
        end

        it 'handles an unsuccessful Google Calendar API request' do
            allow(calendar_client).to receive(:list_events)
                .and_raise(
                    Google::Apis::ClientError.new(
                        'Forbidden',
                        status_code: 403
                    )
                )

            expect do
                service.fetch_changes
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'handles a connection timeout when retrieving changes' do
            allow(calendar_client).to receive(:list_events).and_raise(Timeout::Error)

            expect do
                service.fetch_changes
            end.to raise_error(GoogleCalendarService::Error)
        end

        it 'does not retrieve changes when authorization fails' do
            allow(oauth_service).to receive(:refresh_access_token)
                .with(connection)
                .and_raise(
                    GoogleCalendarOauthService::Error,
                    'Unable to refresh access token'
                )

            expect(calendar_client).not_to receive(:list_events)

            expect do
                service.fetch_changes
            end.to raise_error(GoogleCalendarService::Error)
        end
    end
end
