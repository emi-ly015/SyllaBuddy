require 'rails_helper'
require 'uri'

RSpec.describe 'Google Calendar connections', type: :request do
    include Devise::Test::IntegrationHelpers
    include ActiveJob::TestHelper
    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:connection_attributes) do
        {
            google_account_email: 'student@gmail.com',
            access_token: 'test_access_token',
            refresh_token: 'test_refresh_token',
            token_expires_at: 1.hour.from_now
        }
    end

    context 'when the user is not signed in' do
        it 'requires authentication to view the connection page' do
            get '/google_calendar_connection/new'

            expect(response).to redirect_to(new_user_session_path)
        end

        it 'requires authentication to initiate authorization' do
            post '/google_calendar_connection'

            expect(response).to redirect_to(new_user_session_path)
        end

        it 'requires authentication to view connection status' do
            get '/google_calendar_connection'

            expect(response).to redirect_to(new_user_session_path)
        end

        it 'requires authentication to process an OAuth callback' do
            get '/google_calendar/callback', params: {
                code: 'test_authorization_code',
                state: 'test_state'
            }

            expect(response).to redirect_to(new_user_session_path)
        end
    end

    context 'when the user is signed in' do
        before do
            sign_in user
        end

        describe 'GET /google_calendar_connection/new' do
            it 'displays the Google Calendar connection page' do
                get '/google_calendar_connection/new'

                expect(response).to have_http_status(:ok)
                expect(response.body).to include(
                    'Connect Google Calendar'
                )
            end
        end

        describe 'GET /google_calendar_connection' do
            context 'when Google Calendar is connected' do
                before do
                    user.create_google_calendar_connection!(
                        connection_attributes
                    )
                end

                it 'displays the connected Google account' do
                    get '/google_calendar_connection'

                    expect(response).to have_http_status(:ok)
                    expect(response.body).to include(
                        'student@gmail.com'
                    )
                end

                it 'does not expose the stored credentials' do
                    get '/google_calendar_connection'

                    expect(response.body).not_to include(
                        'test_access_token',
                        'test_refresh_token'
                    )
                end
            end

            context 'when Google Calendar is not connected' do
                it 'redirects to the connection page' do
                    get '/google_calendar_connection'

                    expect(response).to redirect_to(
                        new_google_calendar_connection_path
                    )
                end
            end
        end

        describe 'POST /google_calendar_connection' do
            context 'when Google Calendar is already connected' do
                before do
                    user.create_google_calendar_connection!(
                        connection_attributes
                    )
                end

                it 'redirects to the existing connection' do
                    post '/google_calendar_connection'

                    expect(response).to redirect_to(
                        google_calendar_connection_path
                    )
                end

                it 'does not create a duplicate connection' do
                    expect {
                        post '/google_calendar_connection'
                    }.not_to change(GoogleCalendarConnection, :count)
                end
            end
        end

        describe 'GET /google_calendar/callback' do
            context 'when the OAuth state is invalid' do
                it 'rejects a callback without a state parameter' do
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code'
                    }

                    expect(response).to redirect_to(
                        new_google_calendar_connection_path
                    )

                    expect(
                        user.reload.google_calendar_connection
                    ).to be_nil
                end

                it 'rejects an unsolicited callback' do
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: 'invalid_state'
                    }

                    expect(response).to redirect_to(
                        new_google_calendar_connection_path
                    )

                    expect(
                        user.reload.google_calendar_connection
                    ).to be_nil
                end
            end
        end

        context 'when connecting Google Calendar' do
            let(:oauth_service) do
                double('GoogleCalendarOauthService')
            end

            let(:credentials) do
                {
                    google_account_email: 'student@gmail.com',
                    access_token: 'test_access_token',
                    refresh_token: 'test_refresh_token',
                    token_expires_at: 1.hour.from_now
                }
            end

            before do
                allow(GoogleCalendarOauthService).to receive(:new)
                    .and_return(oauth_service)

                allow(oauth_service).to receive(:authorization_url) do |state:|
                    query = URI.encode_www_form(state: state)

                    "https://accounts.google.com/o/oauth2/v2/auth?#{query}"
                end

                allow(oauth_service).to receive(:exchange_code)
                    .with(code: 'test_authorization_code')
                    .and_return(credentials)
            end

            def initiate_authorization
                post '/google_calendar_connection'
                URI.decode_www_form(
                    URI.parse(response.location).query
                ).to_h.fetch('state')
            end

            it 'redirects the student to Google for authorization' do
                post '/google_calendar_connection'

                expect(response).to have_http_status(:redirect)

                expect(URI.parse(response.location).host).to eq(
                    'accounts.google.com'
                )
            end

            it 'generates a non-empty OAuth state' do
                state = initiate_authorization

                expect(state).to be_present
            end

            it 'generates a new state for each authorization attempt' do
                first_state = initiate_authorization
                second_state = initiate_authorization

                expect(second_state).not_to eq(first_state)
            end

            it 'creates a connection after successful authorization' do
                state = initiate_authorization

                expect {
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                }.to change(GoogleCalendarConnection, :count).by(1)

                expect(response).to redirect_to(google_calendar_connection_path)
            end

            it 'schedules notification channel registration after successful authorization' do
                state = initiate_authorization

                expect do
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                end.to have_enqueued_job(
                    RenewGoogleCalendarChannelsJob
                )

                connection = user.reload.google_calendar_connection

                expect(RenewGoogleCalendarChannelsJob).to have_been_enqueued.with(connection)
            end

            it 'does not schedule channel registration when authorization is denied' do
                state = initiate_authorization

                expect do
                    get '/google_calendar/callback', params: {
                        error: 'access_denied',
                        state: state
                    }
                end.not_to have_enqueued_job(RenewGoogleCalendarChannelsJob)
            end

            it 'stores the authorized credentials for the current user' do
                state = initiate_authorization

                get '/google_calendar/callback', params: {
                    code: 'test_authorization_code',
                    state: state
                }

                connection = user.reload.google_calendar_connection

                expect(connection.google_account_email).to eq('student@gmail.com')
                expect(connection.access_token).to eq('test_access_token')

                expect(connection.refresh_token).to eq('test_refresh_token')
            end

            it 'does not create another SyllaBuddy user account' do
                state = initiate_authorization

                expect {
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                }.not_to change(User, :count)
            end

            it 'does not create a connection when authorization is denied' do
                state = initiate_authorization

                expect(oauth_service).not_to receive(:exchange_code)

                expect {
                    get '/google_calendar/callback', params: {
                        error: 'access_denied',
                        state: state
                    }
                }.not_to change(GoogleCalendarConnection, :count)

                expect(response).to redirect_to(
                    new_google_calendar_connection_path
                )
            end

            it 'rejects a callback with a mismatched state' do
                initiate_authorization

                expect(oauth_service).not_to receive(:exchange_code)

                get '/google_calendar/callback', params: {
                    code: 'test_authorization_code',
                    state: 'incorrect_state'
                }

                expect(user.reload.google_calendar_connection).to be_nil

                expect(response).to redirect_to(
                    new_google_calendar_connection_path
                )
            end

            it 'rejects a callback without an authorization code' do
                state = initiate_authorization

                expect(oauth_service).not_to receive(:exchange_code)

                get '/google_calendar/callback', params: {
                    state: state
                }

                expect(user.reload.google_calendar_connection).to be_nil

                expect(response).to redirect_to(
                    new_google_calendar_connection_path
                )
            end

            it 'does not create a connection when the token exchange fails' do
                state = initiate_authorization

                allow(oauth_service).to receive(:exchange_code)
                    .and_raise(GoogleCalendarOauthService::Error)

                expect {
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                }.not_to change(GoogleCalendarConnection, :count)

                expect(response).to redirect_to(
                    new_google_calendar_connection_path
                )
            end

            it 'prevents an OAuth state from being reused' do
                state = initiate_authorization

                expect(oauth_service).to receive(:exchange_code)
                    .with(code: 'test_authorization_code')
                    .once
                    .and_return(credentials)

                get '/google_calendar/callback', params: {
                    code: 'test_authorization_code',
                    state: state
                }

                user.reload.google_calendar_connection.destroy!

                expect {
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                }.not_to change(GoogleCalendarConnection, :count)
            end

            it 'rejects authorization initiated by another user' do
                state = initiate_authorization

                other_user = User.create!(
                    email: 'other-student@nyu.edu',
                    password: 'password123'
                )

                sign_out user
                sign_in other_user

                expect(oauth_service).not_to receive(:exchange_code)

                expect {
                    get '/google_calendar/callback', params: {
                        code: 'test_authorization_code',
                        state: state
                    }
                }.not_to change(GoogleCalendarConnection, :count)
            end
        end
    end
end
