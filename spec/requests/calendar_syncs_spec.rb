require 'rails_helper'

RSpec.describe 'Calendar synchronization', type: :request do
    let(:user) do
        User.create!(
            email: 'calendar-student@nyu.edu',
            password: 'password123'
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other-student@nyu.edu',
            password: 'password123'
        )
    end

    let(:event) do
        Event.create!(
            user: user,
            event_name: 'Software Engineering Exam',
            event_type: 'exam',
            event_time: Time.zone.local(2026, 12, 21, 10, 30),
            location: '2 MTC'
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

    let(:calendar_service) do
        instance_double(GoogleCalendarService)
    end

    let(:sync_path) do
        "/events/#{event.id}/calendar_sync"
    end

    before do
        allow(GoogleCalendarService).to receive(:new)
            .and_return(calendar_service)

        allow(calendar_service).to receive(:create_event)
            .and_return('google_event_123')
    end

    describe 'POST /events/:event_id/calendar_sync' do
        context 'when the user is not signed in' do
            it 'redirects the user to the login page' do
                post sync_path

                expect(response).to redirect_to(new_user_session_path)
            end

            it 'does not attempt to synchronize the event' do
                expect(GoogleCalendarService).not_to receive(:new)
                expect(calendar_service).not_to receive(:create_event)

                post sync_path

                expect(response).to redirect_to(new_user_session_path)
                expect(event.reload.google_calendar_event_id).to be_nil
            end
        end

        context 'when the user is signed in' do
            before do
                sign_in user
            end

            context 'when the event belongs to another user' do
                before do
                    connection
                    event.update!(user: other_user)
                end

                it 'returns a not found response' do
                    expect(
                        Rails.application.routes.recognize_path(
                            sync_path,
                            method: :post
                        )
                    ).to include(
                        controller: 'calendar_syncs',
                        action: 'create',
                        event_id: event.id.to_s
                    )

                    post sync_path

                    expect(response).to have_http_status(:not_found)
                end

                it 'does not synchronize another user\'s event' do
                    expect(GoogleCalendarService).not_to receive(:new)
                    expect(calendar_service).not_to receive(:create_event)

                    post sync_path

                    expect(response).to have_http_status(:not_found)
                    expect(event.reload.google_calendar_event_id).to be_nil
                end
            end

            context 'when the event does not exist' do
                it 'returns a not found response' do
                    expect(
                        Rails.application.routes.recognize_path(
                            '/events/0/calendar_sync',
                            method: :post
                        )
                    ).to include(
                        controller: 'calendar_syncs',
                        action: 'create',
                        event_id: '0'
                    )

                    post '/events/0/calendar_sync'

                    expect(response).to have_http_status(:not_found)
                end
            end

            context 'when the event is not confirmed' do
                 before do
                    connection

                    course = Course.create!(
                        course_code: 'CS-UY 4513',
                        course_name: 'Software Engineering'
                    )

                    syllabus = Syllabus.create!(
                        user: user,
                        course: course,
                        status: 'completed',
                        file: {
                            io: File.open(Rails.root.join('features/fixtures/syllabus.pdf')),
                            filename: 'syllabus.pdf',
                            content_type: 'application/pdf'
                        }
                    )

                    event.update!(syllabus: syllabus, course: course, confirmed: false)
                end

                it 'rejects synchronization of an unconfirmed event' do
                    post sync_path

                    expect(response).to redirect_to(event_path(event))
                    expect(flash[:alert]).to eq(
                        'Only confirmed events can be synced to Google Calendar.'
                    )
                end

                it 'does not send the unconfirmed event to Google Calendar' do
                    expect(calendar_service).not_to receive(:create_event)

                    post sync_path
                end
            end

            context 'when the event is manually created' do
                before do
                    connection
                end

                it 'synchronizes a manually created event without requiring confirmation' do
                    post sync_path

                    expect(event.reload.google_calendar_event_id).to eq('google_event_123')
                end
            end

            context 'when the event is confirmed' do
                before do
                    event.update!(confirmed: true)
                end

                context 'when Google Calendar is not connected' do
                    it 'prompts the user to connect their Google Calendar account' do
                        post sync_path

                        expect(response).to redirect_to(new_google_calendar_connection_path)

                        expect(flash[:alert]).to eq(
                            'A Google Calendar account has not been connected. Would you like to connect your account?'
                        )
                    end

                    it 'does not send the event to Google Calendar' do
                        expect(calendar_service).not_to receive(:create_event)

                        post sync_path
                    end

                    it 'leaves the event unsynchronized' do
                        post sync_path

                        expect(event.reload.google_calendar_event_id).to be_nil
                    end
                end

                context 'when Google Calendar is connected' do
                    before do
                        connection
                    end

                    it 'sends the event to the Google Calendar service' do
                        expect(GoogleCalendarService).to receive(:new)
                            .with(connection: connection)
                            .and_return(calendar_service)

                        expect(calendar_service).to receive(:create_event)
                            .with(event)
                            .and_return('google_event_123')

                        post sync_path
                    end

                    it 'stores the returned Google Calendar event ID' do
                        post sync_path

                        expect(event.reload.google_calendar_event_id).to eq('google_event_123')
                    end

                    it 'redirects the user back to the event' do
                        post sync_path

                        expect(response).to redirect_to(event_path(event))
                    end

                    it 'displays a successful synchronization message' do
                        post sync_path

                        expect(flash[:notice]).to eq(
                            'Event synced to Google Calendar successfully.'
                        )
                    end

                    it 'allows a Free user to synchronize an event' do
                        user.update!(tier: 'free')

                        post sync_path

                        expect(event.reload.google_calendar_event_id)
                            .to eq('google_event_123')
                    end

                    it 'allows a Pro user to synchronize an event' do
                        user.update!(tier: 'pro')

                        post sync_path

                        expect(event.reload.google_calendar_event_id)
                            .to eq('google_event_123')
                    end
                end

                context 'when the event has already been synchronized' do
                    before do
                        connection

                        event.update!(
                            google_calendar_event_id: 'existing_google_event_123'
                        )
                    end

                    it 'does not create another Google Calendar event' do
                        expect(calendar_service).not_to receive(:create_event)

                        post sync_path
                    end

                    it 'preserves the existing Google Calendar event ID' do
                        post sync_path

                        expect(event.reload.google_calendar_event_id)
                            .to eq('existing_google_event_123')
                    end

                    it 'informs the user that the event is already synchronized' do
                        post sync_path

                        expect(response).to redirect_to(event_path(event))

                        expect(flash[:notice]).to eq(
                            'This event has already been synced to Google Calendar.'
                        )
                    end
                end

                context 'when Google Calendar synchronization fails' do
                    before do
                        connection

                        allow(calendar_service).to receive(:create_event)
                            .and_raise(
                                GoogleCalendarService::Error,
                                'Unable to synchronize event'
                            )
                    end

                    it 'does not mark the event as synchronized' do
                        post sync_path

                        expect(event.reload.google_calendar_event_id).to be_nil
                    end

                    it 'redirects the user back to the event with an error message' do
                        post sync_path

                        expect(response).to redirect_to(event_path(event))

                        expect(flash[:alert]).to eq(
                            'Unable to sync this event to Google Calendar. Please try again.'
                        )
                    end
                end
            end
        end
    end
end
