require 'rails_helper'

RSpec.describe 'User Profile', type: :request do
    let(:user) do
        User.create!(
            email: 'profile@nyu.edu',
            password: 'password123'
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other@nyu.edu',
            password: 'password123'
        )
    end

    let(:academic_info) do
        {
            school: 'NYU',
            major: 'CS',
            academic_year: 'Junior'
        }
    end

    before { sign_in user }

    describe 'GET /users/:id' do
        it 'displays saved academic information' do
            user.update!(academic_info)

            get user_path(user)

            expect(response).to have_http_status(:ok)
            expect(response.body).to include('NYU', 'CS', 'Junior')
        end

        it 'displays an edit profile link to the profile owner' do
            get user_path(user)

            expect(response.body).to include('Edit Profile')
        end
    end

    describe 'GET /users/:id/edit' do
        it 'displays existing academic information' do
            user.update!(academic_info)

            get edit_user_path(user)

            expect(response).to have_http_status(:ok)
            expect(response.body).to include('NYU', 'CS', 'Junior')
        end
    end

    describe 'PATCH /users/:id' do
        it 'successfully updates academic information' do
            patch user_path(user), params: { user: academic_info }

            expect(response).to redirect_to(user_path(user))
            expect(user.reload).to have_attributes(academic_info)
        end

        it 'rejects a blank school' do
            user.update!(academic_info)

            patch user_path(user), params: {
                user: { school: '', major: 'Math' }
            }

            expect(response).to have_http_status(422)
            expect(user.reload).to have_attributes(academic_info)
        end

        it 'prevents updating another user profile' do
            other_user.update!(academic_info)

            patch user_path(other_user), params: {
                user: { school: 'Columbia' }
            }

            expect(response).to have_http_status(:forbidden)
            expect(other_user.reload).to have_attributes(academic_info)
        end
    end
end
