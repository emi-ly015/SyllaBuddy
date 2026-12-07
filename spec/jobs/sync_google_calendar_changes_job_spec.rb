require 'rails_helper'
require 'google/apis/calendar_v3'

RSpec.describe 'SyncGoogleCalendarChangesJob', type: :job do
    include ActiveSupport::Testing::TimeHelpers
    include ActiveJob::TestHelper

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
            token_expires_at: 1.hour.from_now,
            sync_token: 'existing_sync_token'
        )
    end

    let(:start_time) do
        Time.zone.local(2026, 12, 21, 10, 30)
    end

    let(:end_time) do
        start_time + 1.hour
    end

    let!(:event) do
        Event.create!(
            user: user,
            event_name: 'Software Engineering Exam',
            event_type: 'exam',
            event_time: start_time,
            end_time: end_time,
            location: '2 MTC',
            google_calendar_event_id: 'google_event_123',
            notifications_enabled: false
        )
    end

    let(:calendar_service) do
        instance_double(GoogleCalendarService)
    end

    let(:remote_event) do
        Google::Apis::CalendarV3::Event.new(
            id: 'google_event_123',
            summary: event.event_name,
            start: Google::Apis::CalendarV3::EventDateTime.new(
                date_time: (start_time + 1.hour).iso8601
            ),
            end: Google::Apis::CalendarV3::EventDateTime.new(
                date_time: (end_time + 1.hour).iso8601
            ),
            location: event.location,
            status: 'confirmed'
        )
    end

    let(:changes) do
        {
            events: [remote_event],
            next_sync_token: 'new_sync_token'
        }
    end

    around do |example|
        travel_to(Time.zone.local(2026, 12, 19, 10, 30)) do
            example.run
        end
    end

    before do
        allow(GoogleCalendarService).to receive(:new)
            .with(connection: connection)
            .and_return(calendar_service)
        allow(calendar_service).to receive(:fetch_changes)
            .and_return(changes)
    end

    after do
        clear_enqueued_jobs
        clear_performed_jobs
    end

    describe '#perform' do
        it 'retrieves changes using the connected Google Calendar account' do
            expect(GoogleCalendarService).to receive(:new)
                .with(connection: connection)
                .and_return(calendar_service)

            expect(calendar_service).to receive(:fetch_changes).and_return(changes)

            SyncGoogleCalendarChangesJob.perform_now(connection)
        end

        it 'updates the start time of a synchronized event' do
            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.event_time).to eq(start_time + 1.hour)
        end

        it 'updates the end time of a synchronized event' do
            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.end_time).to eq(end_time + 1.hour)
        end

        it 'updates the name of a synchronized event' do
            remote_event.summary = 'Rescheduled Software Engineering Exam'

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.event_name)
                .to eq('Rescheduled Software Engineering Exam')
        end

        it 'updates the location of a synchronized event' do
            remote_event.location = '6 MTC'

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.location).to eq('6 MTC')
        end

        it 'removes the local location when it is removed from Google Calendar' do
            remote_event.location = nil

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.location).to be_nil
        end
    end

    describe 'unchanged events and duplicate prevention' do
        it 'does not modify an event when its details have not changed' do
            remote_event.start.date_time = start_time.iso8601
            remote_event.end.date_time = end_time.iso8601

            original_attributes = event.reload.attributes

            travel 1.minute do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end

            expect(event.reload.attributes).to eq(original_attributes)
        end

        it 'does not modify an event when no changes are returned' do
            changes[:events] = []

            original_attributes = event.reload.attributes

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.attributes).to eq(original_attributes)
        end

        it 'does not create a duplicate event during synchronization' do
            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.not_to change(Event, :count)

            expect(event.reload.google_calendar_event_id).to eq('google_event_123')
        end

        it 'does not create duplicates when synchronization is repeated' do
            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.not_to change(Event, :count)

            expect(event.reload.event_time).to eq(start_time + 1.hour)
        end

        it 'does not import an unrelated Google Calendar event' do
            remote_event.id = 'unrelated_google_event'

            original_attributes = event.reload.attributes

            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.not_to change(Event, :count)

            expect(event.reload.attributes).to eq(original_attributes)
        end
    end

    describe 'event ownership' do
        let(:other_user) do
            User.create!(
                email: 'other-student@nyu.edu',
                password: 'password123'
            )
        end

        let!(:other_event) do
            Event.create!(
                user: other_user,
                event_name: 'Another Student Exam',
                event_time: start_time,
                end_time: end_time,
                location: '2 MTC',
                google_calendar_event_id: 'google_event_123'
            )
        end

        it 'updates only the event owned by the connected user' do
            original_attributes = other_event.reload.attributes

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.event_time).to eq(start_time + 1.hour)
            expect(other_event.reload.attributes).to eq(original_attributes)
        end

        it 'does not update an event belonging exclusively to another user' do
            event.update!(google_calendar_event_id: nil)

            original_attributes = other_event.reload.attributes

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(other_event.reload.attributes).to eq(original_attributes)
            expect(event.reload.google_calendar_event_id).to be_nil
        end
    end

    describe 'synchronization token management' do
        it 'stores the next sync token after processing changes' do
            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(connection.reload.sync_token).to eq('new_sync_token')
        end

        it 'stores the next sync token when no changes are returned' do
            changes[:events] = []

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(connection.reload.sync_token).to eq('new_sync_token')
        end

        it 'preserves the existing sync token when retrieval fails' do
            allow(calendar_service).to receive(:fetch_changes)
                .and_raise(
                    GoogleCalendarService::Error,
                    'Unable to retrieve calendar changes'
                )

            original_attributes = event.reload.attributes

            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.to raise_error(GoogleCalendarService::Error)

            expect(connection.reload.sync_token).to eq('existing_sync_token')

            expect(event.reload.attributes).to eq(original_attributes)
        end

        it 'preserves the existing sync token when an event update fails' do
            remote_event.end.date_time = start_time.iso8601

            original_attributes = event.reload.attributes

            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.to raise_error(ActiveRecord::RecordInvalid)

            expect(connection.reload.sync_token).to eq('existing_sync_token')

            expect(event.reload.attributes).to eq(original_attributes)
        end
    end

    describe 'events without an end time' do
        before do
            event.update!(end_time: nil)
        end

        it 'preserves a missing local end time when the default duration is unchanged' do
            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.event_time).to eq(start_time + 1.hour)
            expect(event.end_time).to be_nil
        end

        it 'stores an end time when the Google Calendar duration changes' do
            remote_event.end.date_time =
                (start_time + 3.hours).iso8601

            SyncGoogleCalendarChangesJob.perform_now(connection)

            expect(event.reload.end_time).to eq(start_time + 3.hours)
        end
    end

    describe 'notification integration' do
        it 'schedules a new reminder when a synchronized event is rescheduled' do
            event.update!(notifications_enabled: true)

            clear_enqueued_jobs

            updated_event_time = start_time + 1.hour

            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.to have_enqueued_job(EventReminderJob)
                .with(event.id, updated_event_time)
                .at(updated_event_time - 24.hours)

            expect(event.reload.event_time).to eq(updated_event_time)
        end

        it 'does not schedule another reminder when event details are unchanged' do
            event.update!(notifications_enabled: true)

            remote_event.start.date_time = start_time.iso8601
            remote_event.end.date_time = end_time.iso8601

            clear_enqueued_jobs

            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.not_to have_enqueued_job(EventReminderJob)
        end

        it 'does not schedule a reminder when notifications are disabled' do
            expect do
                SyncGoogleCalendarChangesJob.perform_now(connection)
            end.not_to have_enqueued_job(EventReminderJob)

            expect(event.reload.event_time).to eq(start_time + 1.hour)
        end
    end
end