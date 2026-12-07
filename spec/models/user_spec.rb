require 'rails_helper'

RSpec.describe User, type: :model do
    let(:valid_email) { 'studentemail@nyu.edu' }
    let(:valid_password) { 'password123' }


    describe 'OAuth identity storage' do
        let(:alternate_email) { 'anotherstudent@nyu.edu' }

        def build_user_with_identity(provider: nil, uid: nil, email: valid_email)
            User.new(
                email: email,
                password: valid_password,
                provider: provider,
                uid: uid
            )
        end

        def create_user_with_identity(**attributes)
            user = build_user_with_identity(**attributes)
            user.save!
            user
        end

        describe 'attributes' do
            it 'supports an authentication provider attribute' do
                expect(User.column_names).to include('provider')
            end

            it 'supports an external user identifier attribute' do
                expect(User.column_names).to include('uid')
            end
        end

        describe 'persistence' do
            it 'persists a Google OAuth identity' do
                user = create_user_with_identity(
                    provider: 'google_oauth2',
                    uid: 'google-test'
                )

                user.reload

                expect(user.provider).to eq('google_oauth2')
                expect(user.uid).to eq('google-test')
            end

            it 'persists a GitHub OAuth identity' do
                user = create_user_with_identity(
                    provider: 'github',
                    uid: 'github-test'
                )

                user.reload

                expect(user.provider).to eq('github')
                expect(user.uid).to eq('github-test')
            end

            it 'allows local accounts without an OAuth identity' do
                user = create_user_with_identity

                user.reload

                expect(user.provider).to be_nil
                expect(user.uid).to be_nil
            end
        end

        describe 'uniqueness' do
            it 'enforces unique provider and UID combinations in the database' do
                create_user_with_identity(
                    provider: 'github',
                    uid: 'github-test'
                )

                duplicate_user = build_user_with_identity(
                    email: alternate_email,
                    provider: 'github',
                    uid: 'github-test'
                )

                expect {
                    duplicate_user.save!(validate: false)
                }.to raise_error(ActiveRecord::RecordNotUnique)
            end

            it 'allows the same UID across different providers' do
                create_user_with_identity(
                    provider: 'google_oauth2',
                    uid: 'shared-test-id'
                )

                user = build_user_with_identity(
                    email: alternate_email,
                    provider: 'github',
                    uid: 'shared-test-id'
                )

                expect(user.save).to be true
            end
        end
    end

    describe 'database email uniqueness' do
        let!(:existing_user) do
            User.create!(
                email: valid_email,
                password: valid_password
            )
        end

        it 'rejects duplicate emails when model validations are bypassed' do
            duplicate_user = User.new(
                email: valid_email,
                password: valid_password
            )

            expect {
                duplicate_user.save!(validate: false)
            }.to raise_error(ActiveRecord::RecordNotUnique)
        end

        it 'rejects duplicate emails with different capitalization at the database level' do
            expect {
                User.insert_all!([
                    {
                        email: valid_email.upcase,
                        encrypted_password: existing_user.encrypted_password,
                        created_at: Time.current,
                        updated_at: Time.current
                    }
                ])
            }.to raise_error(ActiveRecord::RecordNotUnique)
        end

        it 'allows different email addresses' do
            expect {
                User.create!(
                    email: 'anotherstudent@nyu.edu',
                    password: valid_password
                )
            }.to change(User, :count).by(1)
        end
    end

    describe 'Devise integration' do
        it 'uses Devise for database authentication' do
            expect(User.devise_modules).to include(:database_authenticatable)
        end

        it 'uses Devise for email and password validations' do
            expect(User.devise_modules).to include(:validatable)
        end

        it 'uses Devise for account registration' do
            expect(User.devise_modules).to include(:registerable)
        end

        it 'uses Devise for OmniAuth authentication' do
            expect(User.devise_modules).to include(:omniauthable)
        end

        it 'supports Google as an OAuth provider' do
            expect(User.omniauth_providers).to include(:google_oauth2)
        end

        it 'supports GitHub as an OAuth provider' do
            expect(User.omniauth_providers).to include(:github)
        end
    end

    describe 'validations' do
        describe 'email' do
            describe 'presence' do
                it 'is invalid without an email' do
                    user = User.new(email: nil, password: valid_password)

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include("can't be blank")
                end
            end

            describe 'format' do
                it 'is invalid with an incorrectly formatted email' do
                    user = User.new(email: 'studentemail', password: valid_password)

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('is invalid')
                end

                it 'is valid with a correctly formatted and unique email' do
                    user = User.new(email: valid_email, password: valid_password)

                    expect(user).to be_valid
                end
            end

            describe 'uniqueness' do
                before do
                    User.create!(email: valid_email, password: valid_password)
                end

                it 'is invalid with a duplicate email' do
                    user = User.new(email: valid_email, password: valid_password)

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end

                it 'is invalid with a duplicate email using different capitalization' do
                    user = User.new(email: 'STUDENTEMAIL@nyu.edu', password: valid_password)

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end
            end
        end

        describe 'password' do
            def build_user_with_password(password)
                User.new(email: valid_email, password: password)
            end

            describe 'presence' do
                it 'is invalid without a password' do
                    user = build_user_with_password(nil)

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include("can't be blank")
                end

                it 'is invalid with an empty password' do
                    user = build_user_with_password('')

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include("can't be blank")
                end

                it 'is invalid with a password consisting of a single space' do
                    user = build_user_with_password(' ')

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include("can't be blank")
                end

                it 'is invalid with a whitespace-only password that meets the minimum length' do
                    user = build_user_with_password(' ' * 8)

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include("can't be blank")
                end

                it 'is valid with a sufficiently long password containing spaces' do
                    user = build_user_with_password('pass word')

                    expect(user).to be_valid
                end
            end

            describe 'length' do
                let(:minimum_length_error) { 'is too short (minimum is 8 characters)' }

                it 'is invalid with a one-character password' do
                    user = build_user_with_password('1')

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include(minimum_length_error)
                end

                it 'is invalid with a password shorter than eight characters' do
                    user = build_user_with_password('pass123')

                    expect(user).not_to be_valid
                    expect(user.errors[:password]).to include(minimum_length_error)
                end

                it 'is valid with a password of exactly eight characters' do
                    user = build_user_with_password('pass1234')

                    expect(user).to be_valid
                end

                it 'is valid with a password longer than eight characters' do
                    user = build_user_with_password(valid_password)

                    expect(user).to be_valid
                end
            end
        end
    end

    describe 'password authentication' do
        let(:user) do
            User.create!(
                email: valid_email,
                password: valid_password
            )
        end

        before do
            user.reload
        end

        it 'stores a hashed password instead of plaintext' do
            expect(user.encrypted_password).to be_present
            expect(user.encrypted_password).not_to eq(valid_password)
        end

        it 'authenticates a user with the correct password' do
            expect(user.valid_password?(valid_password)).to be true
        end

        it 'rejects authentication with an incorrect password' do
            expect(user.valid_password?('incorrectpassword')).to be false
        end
    end

    describe '.find_or_create_from_omniauth' do
        let(:oauth_provider) { 'github' }
        let(:oauth_uid) { 'linked-account-123' }
        let(:oauth_email) { 'oauth.student@nyu.edu' }
        let(:oauth_auth) do
            OmniAuth::AuthHash.new(
                provider: oauth_provider,
                uid: oauth_uid,
                info: {
                    email: oauth_email,
                    name: 'OAuth Student'
                },
                extra: {
                    all_emails: [
                        {
                            email: oauth_email,
                            primary: true,
                            verified: true
                        }
                    ]
                }
            )
        end

        context 'when the OAuth identity is already linked' do
            let!(:existing_user) do
                User.create!(
                    email: oauth_email,
                    password: valid_password,
                    provider: oauth_provider,
                    uid: oauth_uid
                )
            end

            it 'authenticates an existing identity without new email verification evidence' do
                oauth_auth.extra.delete(:all_emails)

                expect(
                    User.find_or_create_from_omniauth(oauth_auth)
                ).to eq(existing_user)
            end

            it 'does not overwrite the stored email without new verification evidence' do
                oauth_auth.extra.delete(:all_emails)
                oauth_auth.info.email = 'different.student@nyu.edu'

                User.find_or_create_from_omniauth(oauth_auth)

                expect(existing_user.reload.email).to eq(oauth_email)
            end
            it 'returns the existing user account' do
                expect(
                    User.find_or_create_from_omniauth(oauth_auth)
                ).to eq(existing_user)
            end

            it 'does not create a duplicate account' do
                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.not_to change(User, :count)
            end

            context 'when the provider email changes' do
                before do
                    oauth_auth.info.email = 'updated.student@nyu.edu'
                end

                it 'identifies the existing account' do
                    expect(
                        User.find_or_create_from_omniauth(oauth_auth)
                    ).to eq(existing_user)
                end

                it 'does not overwrite the existing account email' do
                    User.find_or_create_from_omniauth(oauth_auth)

                    expect(existing_user.reload.email).to eq(oauth_email)
                end
            end
        end

        context 'when the OAuth identity is not linked' do
            it 'creates a new user account' do
                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to change(User, :count).by(1)
            end

            it 'stores the provider and external identifier' do
                user = User.find_or_create_from_omniauth(oauth_auth)

                expect(user.provider).to eq(oauth_provider)
                expect(user.uid).to eq(oauth_uid)
            end

            it 'distinguishes identical UIDs from different providers' do
                other_user = User.create!(
                    email: 'google.student@nyu.edu',
                    password: valid_password,
                    provider: 'google_oauth2',
                    uid: oauth_uid
                )

                user = User.find_or_create_from_omniauth(oauth_auth)

                expect(user).not_to eq(other_user)
                expect(user.provider).to eq(oauth_provider)
                expect(user.uid).to eq(oauth_uid)
            end
        end

        context 'when the email belongs to an unlinked local account' do
            let!(:local_user) do
                User.create!(
                    email: oauth_email,
                    password: valid_password
                )
            end

            it 'rejects automatic account linking by email' do
                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ActiveRecord::RecordInvalid)
            end

            it 'does not modify the existing local account identity' do
                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ActiveRecord::RecordInvalid)

                expect(local_user.reload.provider).to be_nil
                expect(local_user.uid).to be_nil
            end
        end

        context 'when the OAuth identity is invalid' do
            it 'rejects a missing authentication response' do
                expect {
                    User.find_or_create_from_omniauth(nil)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects a missing external identifier' do
                oauth_auth.uid = nil

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects an unsupported provider' do
                oauth_auth.provider = 'unsupported_provider'

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects a missing email address' do
                oauth_auth.info.email = nil

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects a blank email address' do
                oauth_auth.info.email = ' '

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects a missing information object' do
                oauth_auth.delete(:info)

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
              }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end

            it 'rejects a blank external identifier' do
                oauth_auth.uid = ' '

                expect {
                    User.find_or_create_from_omniauth(oauth_auth)
                }.to raise_error(ArgumentError, 'Invalid OAuth identity')
            end
        end
    end

    describe 'OAuth email ownership verification' do
        let(:oauth_email) { 'verified.student@nyu.edu' }
        let(:oauth_uid) { 'verified-account-test' }

        def register_oauth_user
            User.public_send(registration_method, oauth_auth)
        end

        def expect_email_verification_rejection
            expect {
                register_oauth_user
            }.to raise_error(
                ArgumentError,
                'OAuth email is not verified'
            )
        end

        shared_examples 'OAuth email verification' do
            it 'creates an account with verified email ownership' do
                expect {
                    register_oauth_user
                }.to change(User, :count).by(1)
            end

            context 'when email ownership is unverified' do
                before do
                    mark_email_unverified
                end

                it 'rejects account creation' do
                    expect_email_verification_rejection
                end

                it 'does not persist a user account' do
                    expect {
                        expect_email_verification_rejection
                    }.not_to change(User, :count)
                end
            end

            context 'when verification evidence is missing' do
                before do
                    remove_email_verification
                end

                it 'rejects account creation' do
                    expect_email_verification_rejection
                end
            end
        end

        shared_examples 'Google email verification' do
            let(:oauth_auth) do
                OmniAuth::AuthHash.new(
                    provider: 'google_oauth2',
                    uid: oauth_uid,
                    info: {
                        email: oauth_email,
                        unverified_email: oauth_email,
                        email_verified: true
                    }
                )
            end

            def mark_email_unverified
                oauth_auth.info.email_verified = false
            end

            def remove_email_verification
                oauth_auth.info.delete(:email_verified)
            end

            include_examples 'OAuth email verification'

            it 'rejects a non-boolean verification value' do
                oauth_auth.info.email_verified = 'true'

                expect_email_verification_rejection
            end
        end

        shared_examples 'GitHub email verification' do
            let(:oauth_auth) do
                OmniAuth::AuthHash.new(
                    provider: 'github',
                    uid: oauth_uid,
                    info: {
                        email: oauth_email
                    },
                    extra: {
                        all_emails: [
                            {
                                email: oauth_email,
                                primary: true,
                                verified: true
                            }
                        ]
                    }
                )
            end

            def mark_email_unverified
                oauth_auth.extra.all_emails.first['verified'] = false
            end

            def remove_email_verification
                oauth_auth.extra.delete(:all_emails)
            end

            include_examples 'OAuth email verification'

            it 'rejects an empty email collection' do
                oauth_auth.extra.all_emails = []

                expect_email_verification_rejection
            end

            it 'rejects verification of a different email address' do
                oauth_auth.extra.all_emails.first['email'] =
                    'different.student@nyu.edu'

                expect_email_verification_rejection
            end

            it 'rejects a non-primary email' do
                oauth_auth.extra.all_emails.first['primary'] = false

                expect_email_verification_rejection
            end

            it 'rejects a non-boolean verification value' do
                oauth_auth.extra.all_emails.first['verified'] = 'true'

                expect_email_verification_rejection
            end
        end

        describe '.find_or_create_from_omniauth' do
            let(:registration_method) { :find_or_create_from_omniauth }

            context 'with Google authentication' do
                include_examples 'Google email verification'
            end

            context 'with GitHub authentication' do
                include_examples 'GitHub email verification'
            end
        end

        describe '.create_from_omniauth' do
            let(:registration_method) { :create_from_omniauth }

            context 'with Google authentication' do
                include_examples 'Google email verification'
            end

            context 'with GitHub authentication' do
                include_examples 'GitHub email verification'
            end
        end
    end

    describe 'Google Calendar connection' do
        let (:calendar_user) do
            User.create!(
                email: 'calendar-student@nyu.edu',
                password: 'password123'
            )
        end

        it 'has one Google Calendar connection' do
            association = described_class.reflect_on_association(:google_calendar_connection)
            expect(association).not_to be_nil
            expect(association.macro).to eq(:has_one)
        end

        it 'returns nil when the user has not connected Google Calendar' do
            expect(calendar_user.google_calendar_connection).to be_nil
        end

        it "returns the user's connected Google Calendar account" do
            connection = GoogleCalendarConnection.create!(
                user: calendar_user,
                google_account_email: 'student@gmail.com',
                access_token: 'test_access_token',
                refresh_token: 'test_refresh_token',
                token_expires_at: 1.hour.from_now
            )

            expect(calendar_user.reload.google_calendar_connection).to eq(connection)
        end

        it 'removes the Google Calendar connection when the user is deleted' do
            connection = GoogleCalendarConnection.create!(
                user: calendar_user,
                google_account_email: 'student@gmail.com',
                access_token: 'test_access_token',
                refresh_token: 'test_refresh_token',
                token_expires_at: 1.hour.from_now
            )

            calendar_user.destroy!

            expect(GoogleCalendarConnection.exists?(connection.id)).to be false
        end
    end

    describe 'subscription tier database constraint' do
        it 'prevents a null subscription tier at the database level' do
            user = User.create!(
                email: 'tier-test@nyu.edu',
                password: 'password123'
            )

            expect {
                user.update_column(:tier, nil)
            }.to raise_error(ActiveRecord::NotNullViolation)
        end
    end
end
