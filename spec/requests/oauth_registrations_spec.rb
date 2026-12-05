require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'OAuth Registration', type: :request do
    describe 'Google registration' do
        let(:google_email) { 'google.student@nyu.edu' }
        let(:google_uid) { 'google-test' }

        around do |example|
            previous_test_mode = OmniAuth.config.test_mode
            previous_mock = OmniAuth.config.mock_auth[:google_oauth2]

            begin
                OmniAuth.config.test_mode = true

                OmniAuth.config.mock_auth[:google_oauth2] =
                    OmniAuth::AuthHash.new(
                        provider: 'google_oauth2',
                        uid: google_uid,
                        info: {
                            email: google_email,
                            name: 'Google Student'
                        }
                    )

                example.run
            ensure
                OmniAuth.config.test_mode = previous_test_mode
                OmniAuth.config.mock_auth[:google_oauth2] = previous_mock
            end
        end

        def register_with_google
            post user_google_oauth2_omniauth_authorize_path
            follow_redirect!
        end

        it 'creates a new user account' do
            expect {
                register_with_google
            }.to change(User, :count).by(1)
        end

        it 'stores the email returned by Google' do
            register_with_google

            expect(User.find_by(email: google_email)).to be_present
        end

        it 'stores the Google provider and external identifier' do
            register_with_google

            user = User.find_by!(email: google_email)

            expect(user.provider).to eq('google_oauth2')
            expect(user.uid).to eq(google_uid)
        end

        it 'authenticates the newly registered Google user' do
            register_with_google

            user = User.find_by!(email: google_email)

            expect(request.env['warden'].user(:user)).to eq(user)
        end

        it 'redirects to the application homepage' do
            register_with_google

            expect(response).to redirect_to(root_path)
        end

        it 'displays a successful Google registration message' do
            register_with_google
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                'Account registered successfully with Google'
            )
        end
    end

    describe 'GitHub registration' do
        let(:github_email) { 'github.student@nyu.edu' }
        let(:github_uid) { 'github-test' }

        around do |example|
            previous_test_mode = OmniAuth.config.test_mode
            previous_mock = OmniAuth.config.mock_auth[:github]

            begin
                OmniAuth.config.test_mode = true

                OmniAuth.config.mock_auth[:github] =
                    OmniAuth::AuthHash.new(
                        provider: 'github',
                        uid: github_uid,
                        info: {
                            email: github_email,
                            name: 'GitHub Student'
                        }
                    )

                example.run
            ensure
                OmniAuth.config.test_mode = previous_test_mode
                OmniAuth.config.mock_auth[:github] = previous_mock
            end
        end

        def register_with_github
            post user_github_omniauth_authorize_path
            follow_redirect!
        end

        it 'creates a new user account' do
            expect {
                register_with_github
            }.to change(User, :count).by(1)
        end

        it 'stores the email returned by GitHub' do
            register_with_github

            expect(User.find_by(email: github_email)).to be_present
        end

        it 'stores the GitHub provider and external identifier' do
            register_with_github

            user = User.find_by!(email: github_email)

            expect(user.provider).to eq('github')
            expect(user.uid).to eq(github_uid)
        end

        it 'authenticates the newly registered GitHub user' do
            register_with_github

            user = User.find_by!(email: github_email)

            expect(request.env['warden'].user(:user)).to eq(user)
        end

        it 'redirects to the application homepage' do
            register_with_github

            expect(response).to redirect_to(root_path)
        end

        it 'displays a successful GitHub registration message' do
            register_with_github
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                'Account registered successfully with GitHub'
            )
        end
    end
end