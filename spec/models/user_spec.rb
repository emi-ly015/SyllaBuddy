require 'rails_helper'


RSpec.describe User, type: :model do
    describe 'validations' do
        context 'email' do
            it 'is invalid without an email' do
                user = User.new(email: nil)

                expect(user).not_to be_valid
                expect(user.errors[:email]).to include("can't be blank")
            end
        end
    end
end