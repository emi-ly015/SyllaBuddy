
require 'rails_helper'
require 'capybara/rspec'

RSpec.describe 'User Registration', type: :request do
    describe 'Devise registration integration' do
        let(:user_mapping) { Devise.mappings[:user] }

        it 'uses the Devise registration controller' do
            expect(RegistrationsController.superclass).to eq(Devise::RegistrationsController)
        end

        it 'registers User as a Devise-managed resource' do
            expect(user_mapping).to be_present
        end

        it 'maps Devise registration to the custom registration controller' do
            expect(user_mapping&.controllers&.fetch(:registrations))
                .to eq('registrations')
        end
    end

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
                    post user_registration_path, params: valid_params
                }.to change(User, :count).by(1)
            end

            context 'after submitting the registration form' do
                before do
                    post user_registration_path, params: valid_params
                end

                it 'saves the submitted email address' do
                    expect(User.find_by(email: valid_email)).to be_present
                end

                it 'creates an account that authenticates with the submitted password' do
                    user = User.find_by!(email: valid_email)

                    expect(user.valid_password?(valid_password)).to be true
                end

                it 'redirects to the application homepage' do
                    expect(response).to redirect_to(root_path)
                end

                it 'authenticates the user after successful registration' do
                    expect(request.env['warden'].authenticated?(:user)).to be true
                end

                it 'authenticates the newly created user account' do
                    user = User.find_by!(email: valid_email)

                    expect(request.env['warden'].user(:user)).to eq(user)
                end

                context 'after following the redirect' do
                    let(:homepage) { Capybara.string(response.body) }

                    before do
                        follow_redirect!
                    end

                    it 'displays a successful registration message' do
                        expect(homepage).to have_content(
                            'Account was successfully created'
                        )
                    end

                    it 'does not display validation errors after successful registration' do
                        expect(homepage).not_to have_content("can't be blank")
                        expect(homepage).not_to have_content('is too short')
                    end

                    it 'maintains the authenticated session across subsequent requests' do
                        user = User.find_by!(email: valid_email)

                        expect(request.env['warden'].user(:user)).to eq(user)

                        get root_path

                        expect(request.env['warden'].user(:user)).to eq(user)
                    end
                end
            end
        end

        context 'with invalid registration information' do
            it 'does not authenticate a user after unsuccessful registration' do
                post user_registration_path, params: {
                    user: {
                        email: 'studentemail@nyu.edu',
                        password: ''
                    }
                }

                expect(request.env['warden'].authenticated?(:user)).to be false
            end
        end
    end
end
