require 'rails_helper'


RSpec.describe User, type: :model do
    describe 'validations' do
        context 'email' do
            it 'is invalid without an email' do
                user = User.new(email: nil)

                expect(user).not_to be_valid
                expect(user.errors[:email]).to include("can't be blank")
            end
            it 'is invalid with a duplicate email' do
                User.create!(email: 'studentemail@nyu.edu')
                user = User.new(email: 'studentemail@nyu.edu')

                expect(user).not_to be_valid
                expect(user.errors[:email]).to include('has already been taken')
            end
        end
    end
end