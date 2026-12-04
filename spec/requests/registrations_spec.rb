require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'User Registration', type: :request do
    describe 'GET /register' do
        context 'when displaying the registration page' do
            let(:registration_page) { Capybara.string(response.body) }

            before do
                get new_user_registration_path
            end

            it 'successfully displays the registration page' do
                expect(response).to have_http_status(:ok)
            end

            it 'displays an email input field' do
                expect(registration_page).to have_field('Email', type: 'email')
            end

            it 'displays a password input field' do
                expect(registration_page).to have_field('Password', type: 'password')
            end

            it 'displays a Create Account button' do
                expect(registration_page).to have_button('Create Account')
            end
        end

        it 'does not create an account when displaying the registration page' do
            expect {
                get new_user_registration_path
            }.not_to change(User, :count)
        end
    end

    describe 'POST /register' do
        context 'with valid registration information' do
            let(:valid_email) { 'studentemail@nyu.edu' }
            let(:valid_password) { 'password123' }

            let(:valid_params) do
                {
                    user: {
                        email: valid_email,
                        password: valid_password
                    }
                }
            end

            it 'creates a new user account' do
                expect {
                    post new_user_registration_path, params: valid_params
                }.to change(User, :count).by(1)
            end

            it 'saves the submitted email address' do
                post new_user_registration_path, params: valid_params

                expect(User.find_by(email: valid_email)).to be_present
            end

            it 'creates an account that authenticates with the submitted password' do
                post new_user_registration_path, params: valid_params

                user = User.find_by!(email: valid_email)

                expect(user.authenticate(valid_password)).to eq(user)
            end

            it 'redirects to the application homepage' do
                post new_user_registration_path, params: valid_params

                expect(response).to redirect_to(root_path)
            end

            it 'displays a successful registration message' do
                post new_user_registration_path, params: valid_params
                follow_redirect!

                expect(Capybara.string(response.body)).to have_content(
                    'Account was successfully created'
                )
            end

            it 'does not display validation errors after successful registration' do
                post new_user_registration_path, params: valid_params
                follow_redirect!

                registration_page = Capybara.string(response.body)

                expect(registration_page).not_to have_content("can't be blank")
                expect(registration_page).not_to have_content('is too short')
            end
        end
    end
end