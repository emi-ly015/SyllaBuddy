require 'rails_helper'

RSpec.describe User, type: :model do
    describe 'validations' do
        describe 'email' do
            describe 'presence' do
                it 'is invalid without an email' do
                    user = User.new(email: nil, password: 'password123')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include("can't be blank")
                end
            end

            describe 'format' do
                it 'is invalid with an incorrectly formatted email' do
                    user = User.new(email: 'studentemail', password: 'password123')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('is invalid')
                end

                it 'is valid with a correctly formatted and unique email' do
                    user = User.new(email: 'studentemail@nyu.edu', password: 'password123')

                    expect(user).to be_valid
                end
            end

            describe 'uniqueness' do
                before do
                    User.create!(email: 'studentemail@nyu.edu', password: 'password123')
                end

                it 'is invalid with a duplicate email' do
                    user = User.new(email: 'studentemail@nyu.edu', password: 'password123')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end

                it 'is invalid with a duplicate email using different capitalization' do
                    user = User.new(email: 'STUDENTEMAIL@nyu.edu', password: 'password123')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end
            end
        end
    end

    describe 'password authentication' do
        let(:password) { 'password123' }

        let(:user) do
            User.create!(
                email: 'studentemail@nyu.edu',
                password: password
            )
        end

        it 'stores a hashed password instead of plaintext' do
            user.reload

            expect(user.password_digest).to be_present
            expect(user.password_digest).not_to eq(password)
        end

        it 'authenticates a user with the correct password' do
            expect(user.reload.authenticate(password)).to eq(user)
        end

        it 'rejects authentication with an incorrect password' do
            expect(user.reload.authenticate('incorrectpassword')).to be false
        end
    end
end
