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
            User.create!(email: valid_email, password: valid_password)
        end
        before do
            user.reload
        end

        it 'stores a hashed password instead of plaintext' do 
            expect(user.encrypted_password).to be_present
            expect(user.encrypted_password).not_to eq(valid_password)
        end

        it 'authenticates a user with the correct password' do
            expect(user.reload.valid_password?(valid_password)).to be true
        end

        it 'rejects authentication with an incorrect password' do
            expect(user.reload.valid_password?('incorrectpassword')).to be false
        end
    end
end