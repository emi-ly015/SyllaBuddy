require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'academic information' do
    let(:user) do
      User.create!(
        email: 'profile_test@nyu.edu',
        password: 'password123'
      )
    end

    it 'successfully updates academic information' do
      user.update!(
        school: 'NYU',
        major: 'CS',
        academic_year: 'Junior'
      )

      expect(user.reload).to have_attributes(
        school: 'NYU',
        major: 'CS',
        academic_year: 'Junior'
      )
    end
  end
end