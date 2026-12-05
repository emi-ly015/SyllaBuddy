require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'OAuth Registration', type: :request do
    shared_examples 'successful OAuth registration' do
        around do |example|
            previous_test_mode = OmniAuth.config.test_mode
            previous_mock = OmniAuth.config.mock_auth[provider]

            begin
                OmniAuth.config.test_mode = true

                OmniAuth.config.mock_auth[provider] =
                    OmniAuth::AuthHash.new(
                        provider: provider.to_s,
                        uid: oauth_uid,
                        info: {
                            email: oauth_email,
                            name: oauth_name
                        }
                    )

                example.run
            ensure
                OmniAuth.config.test_mode = previous_test_mode
                OmniAuth.config.mock_auth[provider] = previous_mock
            end
        end

        def register_with_oauth
            post authorization_path
            follow_redirect!
        end

        it 'creates a new user account' do
            expect {
                register_with_oauth
            }.to change(User, :count).by(1)
        end

        it 'stores the email returned by the provider' do
            register_with_oauth

            expect(User.find_by(email: oauth_email)).to be_present
        end

        it 'stores the provider and external identifier' do
            register_with_oauth

            user = User.find_by!(email: oauth_email)

            expect(user.provider).to eq(provider.to_s)
            expect(user.uid).to eq(oauth_uid)
        end

        it 'authenticates the newly registered user' do
            register_with_oauth

            user = User.find_by!(email: oauth_email)

            expect(request.env['warden'].user(:user)).to eq(user)
        end

        it 'redirects to the application homepage' do
            register_with_oauth

            expect(response).to redirect_to(root_path)
        end

        it 'displays a successful registration message' do
            register_with_oauth
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                success_message
            )
        end
    end

    
    shared_examples 'unsuccessful OAuth registration' do
        around do |example|
            previous_test_mode = OmniAuth.config.test_mode
            previous_mock = OmniAuth.config.mock_auth[provider]

            begin
                OmniAuth.config.test_mode = true
                OmniAuth.config.mock_auth[provider] = oauth_failure

                example.run
            ensure
                OmniAuth.config.test_mode = previous_test_mode
                OmniAuth.config.mock_auth[provider] = previous_mock
            end
        end

        def attempt_oauth_registration
            post authorization_path
            follow_redirect!
        end

        it 'does not create a new user account' do
            expect {
                attempt_oauth_registration
            }.not_to change(User, :count)
        end

        it 'redirects back to the registration page' do
            attempt_oauth_registration

            expect(response).to redirect_to(new_user_registration_path)
        end

        it 'displays an appropriate registration error message' do
            attempt_oauth_registration
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(failure_message)
        end

        it 'does not authenticate the user' do
            attempt_oauth_registration
            follow_redirect!

            expect(request.env['warden'].user(:user)).to be_nil
        end
    end


    describe 'Google registration' do
        let(:provider) { :google_oauth2 }
        let(:oauth_email) { 'google.student@nyu.edu' }
        let(:oauth_uid) { 'google-test' }
        let(:oauth_name) { 'Google Student' }

        let(:authorization_path) do
            user_google_oauth2_omniauth_authorize_path
        end

        let(:success_message) do
            'Account registered successfully with Google'
        end

        let(:failure_message) do
            'Account registration with Google failed'
        end

        include_examples 'successful OAuth registration'

        context 'when the user cancels authorization' do
            let(:oauth_failure) { :access_denied }

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when the provider rejects authentication' do
            let(:oauth_failure) { :invalid_credentials }

            include_examples 'unsuccessful OAuth registration'
        end
    end
    
    describe 'GitHub registration' do
        let(:provider) { :github }
        let(:oauth_email) { 'github.student@nyu.edu' }
        let(:oauth_uid) { 'github-test' }
        let(:oauth_name) { 'GitHub Student' }

        let(:authorization_path) do
            user_github_omniauth_authorize_path
        end

        let(:success_message) do
            'Account registered successfully with GitHub'
        end

        let(:failure_message) do
            'Account registration with GitHub failed'
        end

        include_examples 'successful OAuth registration'

        context 'when the user cancels authorization' do
            let(:oauth_failure) { :access_denied }

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when the provider rejects authentication' do
            let(:oauth_failure) { :invalid_credentials }

            include_examples 'unsuccessful OAuth registration'
        end
    end
end