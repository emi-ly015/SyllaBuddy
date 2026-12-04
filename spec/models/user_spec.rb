require 'rails_helper'

RSpec.describe User, type: :model do
    describe 'validations' do
        context 'email' do
            it 'is invalid without an email' do
                user = User.new(email: nil)

                expect(user).not_to be_valid
                expect(user.errors[:email]).to include("can't be blank")
            end

            it 'is invalid with an incorrectly formatted email' do
                user = User.new(email: 'studentemail')

                expect(user).not_to be_valid
                expect(user.errors[:email]).to include('is invalid')
            end

            it 'is valid with a correctly formatted and unique email' do
                user = User.new(email: 'studentemail@nyu.edu')

                expect(user).to be_valid
            end

            context 'when an account with the email already exists' do
                before do
                    User.create!(email: 'studentemail@nyu.edu')
                end

                it 'is invalid with a duplicate email' do
                    user = User.new(email: 'studentemail@nyu.edu')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end

                it 'is invalid with a duplicate email using different capitalization' do
                    user = User.new(email: 'STUDENTEMAIL@nyu.edu')

                    expect(user).not_to be_valid
                    expect(user.errors[:email]).to include('has already been taken')
                end
            end
        end
    end
end