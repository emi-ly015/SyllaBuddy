require 'rails_helper'
require 'uri'
require 'net/http'
require 'json'

RSpec.describe 'GoogleCalendarOauthService' do
    include ActiveSupport::Testing::TimeHelpers

    let(:service) do
        GoogleCalendarOauthService.new(
            client_id: 'test_client_id',
            client_secret: 'test_client_secret',
            redirect_uri: 'http://localhost:3000/google_calendar/callback'
        )
    end

    describe '#authorization_url' do
        let(:state) { 'test_oauth_state' }

        let(:authorization_uri) do
            URI.parse(service.authorization_url(state: state))
        end

        let(:query_params) do
            URI.decode_www_form(authorization_uri.query).to_h
        end

        it 'uses the Google authorization endpoint' do
            expect(authorization_uri.scheme).to eq('https')
            expect(authorization_uri.host).to eq('accounts.google.com')
            expect(authorization_uri.path).to eq('/o/oauth2/v2/auth')
        end

        it 'includes the configured client ID' do
            expect(query_params['client_id']).to eq('test_client_id')
        end

        it 'includes the configured callback URL' do
            expect(query_params['redirect_uri']).to eq(
                'http://localhost:3000/google_calendar/callback'
            )
        end

        it 'requests an authorization code' do
            expect(query_params['response_type']).to eq('code')
        end

        it 'requests permission to access Google Calendar events' do
            expect(query_params['scope'].split).to include(
                'https://www.googleapis.com/auth/calendar.events'
            )
        end

        it 'requests access to the Google account identity' do
            expect(query_params['scope'].split).to include(
                'openid',
                'https://www.googleapis.com/auth/userinfo.email'
            )
        end

        it 'requests offline access for background synchronization' do
            expect(query_params['access_type']).to eq('offline')
        end

        it 'requests consent to obtain a refresh token' do
            expect(query_params['prompt']).to eq('consent')
        end

        it 'includes the OAuth state parameter' do
            expect(query_params['state']).to eq(state)
        end

        it 'does not expose the client secret in the authorization URL' do
            expect(authorization_uri.to_s).not_to include(
                'test_client_secret'
            )
        end
    end

    describe '#exchange_code' do
        let(:token_response) do
            {
                access_token: 'new_access_token',
                refresh_token: 'new_refresh_token',
                expires_in: 3600,
                token_type: 'Bearer',
                scope: 'openid https://www.googleapis.com/auth/userinfo.email https://www.googleapis.com/auth/calendar.events'
            }
        end

        let(:account_response) do
            {
                email: 'student@gmail.com',
                email_verified: true
            }
        end

        before do
            allow(Net::HTTP).to receive(:post_form).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: token_response.to_json
                )
            )

            allow(Net::HTTP).to receive(:get_response).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: account_response.to_json
                )
            )
        end

        it 'exchanges the authorization code for credentials' do
            expect(Net::HTTP).to receive(:post_form).with(
                URI('https://oauth2.googleapis.com/token'),
                hash_including(
                    'code' => 'test_authorization_code',
                    'client_id' => 'test_client_id',
                    'client_secret' => 'test_client_secret',
                    'grant_type' => 'authorization_code',
                    'redirect_uri' => 'http://localhost:3000/google_calendar/callback'
                )
            )

            service.exchange_code(code: 'test_authorization_code')
        end

        it 'retrieves the authorized Google account identity' do
            expect(Net::HTTP).to receive(:get_response).with(
                URI('https://openidconnect.googleapis.com/v1/userinfo'),
                hash_including(
                    'Authorization' => 'Bearer new_access_token'
                )
            )

            service.exchange_code(code: 'test_authorization_code')
        end

        it 'returns the credentials and Google account email' do
            freeze_time do
                credentials = service.exchange_code(
                    code: 'test_authorization_code'
                )

                expect(credentials).to include(
                    google_account_email: 'student@gmail.com',
                    access_token: 'new_access_token',
                    refresh_token: 'new_refresh_token',
                    token_expires_at: 1.hour.from_now
                )
            end
        end

        it 'rejects an unsuccessful token exchange' do
            allow(Net::HTTP).to receive(:post_form).and_return(
                instance_double(
                    Net::HTTPBadRequest,
                    code: '400',
                    body: { error: 'invalid_grant' }.to_json
                )
            )

            expect {
                service.exchange_code(code: 'invalid_code')
            }.to raise_error(GoogleCalendarOauthService::Error)
        end

        it 'rejects credentials without a refresh token' do
            token_response.delete(:refresh_token)

            allow(Net::HTTP).to receive(:post_form).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: token_response.to_json
                )
            )

            expect {
                service.exchange_code(code: 'test_authorization_code')
            }.to raise_error(GoogleCalendarOauthService::Error)
        end

        it 'rejects an unverified Google account email' do
            account_response[:email_verified] = false

            allow(Net::HTTP).to receive(:get_response).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: account_response.to_json
                )
            )

            expect {
                service.exchange_code(code: 'test_authorization_code')
            }.to raise_error(GoogleCalendarOauthService::Error)
        end

        it 'rejects authorization without Calendar permissions' do
            token_response[:scope] = 'openid https://www.googleapis.com/auth/userinfo.email'

            allow(Net::HTTP).to receive(:post_form).and_return(
                instance_double(
                    Net::HTTPOK,
                    code: '200',
                    body: token_response.to_json
                )
            )

            expect {
                service.exchange_code(code: 'test_authorization_code')
            }.to raise_error(GoogleCalendarOauthService::Error)
        end
    end

    describe '#refresh_access_token' do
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
                access_token: 'old_access_token',
                refresh_token: 'existing_refresh_token',
                token_expires_at: 1.hour.ago
            )
        end

        context 'when the access token has not expired' do
            before do
                connection.update!(
                    token_expires_at: 1.hour.from_now
                )
            end

            it 'returns the existing access token' do
                expect(
                    service.refresh_access_token(connection)
                ).to eq('old_access_token')
            end

            it 'does not modify the stored credentials' do
                original_attributes = connection.attributes

                service.refresh_access_token(connection)

                expect(connection.reload.attributes).to eq(
                    original_attributes
                )
            end

            it 'does not request new credentials from Google' do
                expect(Net::HTTP).not_to receive(:post_form)

                service.refresh_access_token(connection)
            end
        end

        context 'when the access token has expired' do
            let(:refresh_response) do
                {
                    access_token: 'refreshed_access_token',
                    expires_in: 3600,
                    token_type: 'Bearer'
                }
            end

            before do
                allow(Net::HTTP).to receive(:post_form).and_return(
                    instance_double(
                        Net::HTTPOK,
                        code: '200',
                        body: refresh_response.to_json
                    )
                )
            end

            it 'requests a new access token using the refresh token' do
                expect(Net::HTTP).to receive(:post_form).with(
                    URI('https://oauth2.googleapis.com/token'),
                    hash_including(
                        'client_id' => 'test_client_id',
                        'client_secret' => 'test_client_secret',
                        'refresh_token' => 'existing_refresh_token',
                        'grant_type' => 'refresh_token'
                    )
                )

                service.refresh_access_token(connection)
            end

            it 'returns the refreshed access token' do
                expect(
                    service.refresh_access_token(connection)
                ).to eq('refreshed_access_token')
            end

            it 'persists the refreshed access token and expiration time' do
                freeze_time do
                    service.refresh_access_token(connection)

                    connection.reload

                    expect(connection.access_token).to eq(
                        'refreshed_access_token'
                    )

                    expect(connection.token_expires_at).to eq(
                        1.hour.from_now
                    )
                end
            end

            it 'preserves the existing refresh token when no replacement is returned' do
                service.refresh_access_token(connection)

                expect(connection.reload.refresh_token).to eq(
                    'existing_refresh_token'
                )
            end

            it 'stores a replacement refresh token when one is returned' do
                refresh_response[:refresh_token] = 'replacement_refresh_token'

                allow(Net::HTTP).to receive(:post_form).and_return(
                    instance_double(
                        Net::HTTPOK,
                        code: '200',
                        body: refresh_response.to_json
                    )
                )

                service.refresh_access_token(connection)

                expect(connection.reload.refresh_token).to eq(
                    'replacement_refresh_token'
                )
            end

            it 'preserves the stored credentials when refreshing fails' do
                original_attributes = connection.attributes

                allow(Net::HTTP).to receive(:post_form).and_return(
                    instance_double(
                        Net::HTTPBadRequest,
                        code: '400',
                        body: { error: 'invalid_grant' }.to_json
                    )
                )

                expect {
                    service.refresh_access_token(connection)
                }.to raise_error(GoogleCalendarOauthService::Error)

                expect(connection.reload.attributes).to eq(
                    original_attributes
                )
            end
        end
    end
end
