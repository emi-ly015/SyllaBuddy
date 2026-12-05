require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'OAuth Registration', type: :request do
    around do |example|
        previous_test_mode = OmniAuth.config.test_mode
        previous_mock = OmniAuth.config.mock_auth[provider]

        begin
            OmniAuth.config.test_mode = true
            OmniAuth.config.mock_auth[provider] = oauth_response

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

    shared_examples 'successful OAuth registration' do
        let(:oauth_response) do
            OmniAuth::AuthHash.new(
                provider: provider.to_s,
                uid: oauth_uid,
                info: {
                    email: oauth_email,
                    name: oauth_name
                }
            )
        end

        it 'creates a new user account' do
            expect {
                attempt_oauth_registration
            }.to change(User, :count).by(1)
        end

        it 'stores the email returned by the provider' do
            attempt_oauth_registration

            expect(User.find_by(email: oauth_email)).to be_present
        end

        it 'stores the provider and external identifier' do
            attempt_oauth_registration

            user = User.find_by!(email: oauth_email)

            expect(user.provider).to eq(provider.to_s)
            expect(user.uid).to eq(oauth_uid)
        end

        it 'authenticates the newly registered user' do
            attempt_oauth_registration

            user = User.find_by!(email: oauth_email)

            expect(request.env['warden'].user(:user)).to eq(user)
        end

        it 'redirects to the application homepage' do
            attempt_oauth_registration

            expect(response).to redirect_to(root_path)
        end

        it 'displays a successful registration message' do
            attempt_oauth_registration
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                success_message
            )
        end
    end

    shared_examples 'existing OAuth account authentication' do
        let!(:existing_user) do
            User.create!(
                email: oauth_email,
                password: 'password123',
                provider: provider.to_s,
                uid: oauth_uid
            )
        end

        let(:oauth_response) do
            OmniAuth::AuthHash.new(
                provider: provider.to_s,
                uid: oauth_uid,
                info: {
                    email: oauth_email,
                    name: oauth_name
                }
            )
        end

        it 'does not create a duplicate user account' do
            expect {
                attempt_oauth_registration
            }.not_to change(User, :count)
        end

        it 'authenticates the existing user account' do
            attempt_oauth_registration

            expect(request.env['warden'].user(:user)).to eq(
                existing_user
            )
        end

        it 'redirects to the application homepage' do
            attempt_oauth_registration

            expect(response).to redirect_to(root_path)
        end

        it 'maintains authentication after redirecting to the homepage' do
            attempt_oauth_registration
            follow_redirect!

            expect(request.env['warden'].user(:user)).to eq(
                existing_user
            )
        end

        it 'displays a successful authentication message' do
            attempt_oauth_registration
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                sign_in_message
            )
        end
    end

    shared_examples 'OAuth email collision' do
        let!(:local_user) do
            User.create!(
                email: oauth_email,
                password: 'password123'
            )
        end

        let(:oauth_response) do
            OmniAuth::AuthHash.new(
                provider: provider.to_s,
                uid: oauth_uid,
                info: {
                    email: oauth_email,
                    name: oauth_name
                }
            )
        end

        it 'does not create a duplicate account' do
            expect {
                attempt_oauth_registration
            }.not_to change(User, :count)
        end

        it 'does not authenticate the unrelated local account' do
            attempt_oauth_registration
            follow_redirect!

            expect(request.env['warden'].user(:user)).to be_nil
        end

        it 'does not automatically link the OAuth identity' do
            attempt_oauth_registration

            expect(local_user.reload.provider).to be_nil
            expect(local_user.uid).to be_nil
        end

        it 'redirects back to the registration page' do
            attempt_oauth_registration

            expect(response).to redirect_to(new_user_registration_path)
        end

        it 'displays an appropriate registration error message' do
            attempt_oauth_registration
            follow_redirect!

            expect(Capybara.string(response.body)).to have_content(
                failure_message
            )
        end
    end

    shared_examples 'unsuccessful OAuth registration' do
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

            expect(Capybara.string(response.body)).to have_content(
                failure_message
            )
        end

        it 'does not authenticate the user' do
            attempt_oauth_registration
            follow_redirect!

            expect(request.env['warden'].user(:user)).to be_nil
        end
    end

    shared_examples 'OAuth authentication failures' do
        context 'when the user cancels authorization' do
            let(:oauth_response) { :access_denied }

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when the provider rejects authentication' do
            let(:oauth_response) { :invalid_credentials }

            include_examples 'unsuccessful OAuth registration'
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

        let(:sign_in_message) do
            'Signed in successfully with Google'
        end

        context 'when authentication succeeds' do
            include_examples 'successful OAuth registration'
        end

        context 'when the OAuth account is already linked' do
            include_examples 'existing OAuth account authentication'
        end

        context 'when the email belongs to a local account' do
            include_examples 'OAuth email collision'
        end

        include_examples 'OAuth authentication failures'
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

        let(:sign_in_message) do
            'Signed in successfully with GitHub'
        end

        context 'when authentication succeeds' do
            include_examples 'successful OAuth registration'
        end

        context 'when the OAuth account is already linked' do
            include_examples 'existing OAuth account authentication'
        end

        context 'when the email belongs to a local account' do
            include_examples 'OAuth email collision'
        end

        include_examples 'OAuth authentication failures'
    end
end