require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'User Registration', type: :request do
    describe 'GET /register' do
        it 'successfully displays the registration page' do
            get new_user_registration_path

            expect(response).to have_http_status(:ok)
        end

        it 'displays an email input field' do
            get new_user_registration_path

            expect(Capybara.string(response.body)).to have_field('Email', type: 'email')
        end

        it 'displays a password input field' do
            get new_user_registration_path

            expect(Capybara.string(response.body)).to have_field('Password', type: 'password')
        end

        it 'displays a Create Account button' do
            get new_user_registration_path

            expect(Capybara.string(response.body)).to have_button('Create Account')
        end

        it 'does not create an account when displaying the registration page' do
            expect {
                get new_user_registration_path
            }.not_to change(User, :count)
        end
    end
end