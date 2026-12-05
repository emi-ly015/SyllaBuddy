require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'OAuth Registration', type: :request do
    let(:valid_password) { 'password123' }

    let(:oauth_response) { build_oauth_response }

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

    def build_oauth_response(
        response_provider: provider.to_s,
        uid: oauth_uid,
        email: oauth_email
    )
        attributes = {
            provider: response_provider,
            uid: uid,
            info: {
                email: email,
                name: oauth_name
            }
        }

        case response_provider
        when 'google_oauth2'
            attributes[:info][:email_verified] = true
            attributes[:info][:unverified_email] = email
        when 'github'
            attributes[:extra] = {
                all_emails: [
                    {
                        email: email,
                        primary: true,
                        verified: true
                    }
                ]
            }
        end
        OmniAuth::AuthHash.new(attributes)
    end

    def attempt_oauth_registration
        post authorization_path
        follow_redirect!
    end

    shared_examples 'successful OAuth registration' do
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

        it 'allows OAuth registration without requiring the test environment' do
            allow(Rails.env).to receive(:test?).and_return(false)

            expect {
                attempt_oauth_registration
            }.to change(User, :count).by(1)

            expect(request.env['warden'].user(:user)).to be_present
        end
    end

    shared_examples 'existing OAuth account authentication' do
        let!(:existing_user) do
            User.create!(
                email: oauth_email,
                password: valid_password,
                provider: provider.to_s,
                uid: oauth_uid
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
                password: valid_password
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

    shared_examples 'invalid OAuth identity responses' do
        context 'when the response identifies a different provider' do
            let(:oauth_response) do
                build_oauth_response(
                    response_provider: different_provider.to_s
                )
            end

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when the response has no email address' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.info.delete(:email)
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when the response has no external identifier' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.delete(:uid)
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end
    end

    shared_examples 'mismatched linked OAuth identity' do
        let!(:existing_user) do
            User.create!(
                email: oauth_email,
                password: valid_password,
                provider: different_provider.to_s,
                uid: oauth_uid
            )
        end

        let(:oauth_response) do
            build_oauth_response(
                response_provider: different_provider.to_s
            )
        end

        include_examples 'unsuccessful OAuth registration'

        it 'does not modify the existing account identity' do
            attempt_oauth_registration

            existing_user.reload

            expect(existing_user.provider).to eq(
                different_provider.to_s
            )
            expect(existing_user.uid).to eq(oauth_uid)
            expect(existing_user.email).to eq(oauth_email)
        end
    end

    shared_examples 'Google email ownership failures' do
        context 'when Google reports an unverified email' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.info.email_verified = false
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when Google verification evidence is missing' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.info.delete(:email_verified)
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end
    end

    shared_examples 'GitHub email ownership failures' do
        context 'when GitHub reports an unverified email' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.extra.all_emails.first['verified'] = false
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when GitHub verification evidence is missing' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.extra.delete(:all_emails)
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end

        context 'when GitHub verifies a different email address' do
            let(:oauth_response) do
                build_oauth_response.tap do |auth|
                    auth.extra.all_emails.first['email'] =
                        'different.student@nyu.edu'
                end
            end

            include_examples 'unsuccessful OAuth registration'
        end
    end
    
    shared_examples 'OAuth registration scenarios' do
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

        include_examples 'invalid OAuth identity responses'

        context 'when a mismatched response matches an existing account' do
            include_examples 'mismatched linked OAuth identity'
        end
    end
    
    describe 'Google registration' do
        let(:provider) { :google_oauth2 }
        let(:different_provider) { :github }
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

        include_examples 'OAuth registration scenarios'
        include_examples 'Google email ownership failures'
    end

    describe 'GitHub registration' do
        let(:provider) { :github }
        let(:different_provider) { :google_oauth2 }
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

        include_examples 'OAuth registration scenarios'
        include_examples 'GitHub email ownership failures'
    end
end