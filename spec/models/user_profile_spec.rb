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

    it 'rejects blank school when updating a profile' do
        user.update!(
            school: 'NYU',
            major: 'CS',
            academic_year: 'Junior'
        )

        user.assign_attributes(
            school: '',
            major: 'Math',
            academic_year: 'Senior'
        )

        expect(user.save(context: :profile_update)).to be false

        expect(user.reload).to have_attributes(
            school: 'NYU',
            major: 'CS',
            academic_year: 'Junior'
        )
    end

    it 'allows academic year to be blank' do
        user.assign_attributes(
            school: 'NYU',
            major: 'Math',
            academic_year: ''
        )

        expect(user.save(context: :profile_update)).to be true
        expect(user.reload.academic_year).to eq('')
    end

    it 'allows registration without academic information' do
        expect(user).to be_persisted
        expect(user.school).to be_nil
    end
  end
end