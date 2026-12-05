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
        let(:valid_email) { 'studentemail@nyu.edu' }
        let(:valid_password) { 'password123' }

        def warden
            request.env['warden']
        end

        context 'with valid registration information' do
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
                let(:registered_user) { User.find_by!(email: valid_email) }

                before do
                    post user_registration_path, params: valid_params
                end

                it 'saves the submitted email address' do
                    expect(User.find_by(email: valid_email)).to be_present
                end

                it 'creates an account that authenticates with the submitted password' do
                    expect(registered_user.valid_password?(valid_password)).to be true
                end

                it 'redirects to the application homepage' do
                    expect(response).to redirect_to(root_path)
                end

                it 'authenticates the user after successful registration' do
                    expect(warden.authenticated?(:user)).to be true
                end

                it 'authenticates the newly created user account' do
                    expect(warden.user(:user)).to eq(registered_user)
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
                        expect(warden.user(:user)).to eq(registered_user)

                        get root_path

                        expect(warden.user(:user)).to eq(registered_user)
                    end
                end
            end
        end

        context 'with invalid registration information' do
            let(:registration_page) { Capybara.string(response.body) }

            context 'when the email already exists' do
                before do
                    User.create!(
                        email: valid_email,
                        password: valid_password
                    )
                end

                it 'does not create a duplicate account' do
                    expect {
                        post user_registration_path, params: {
                            user: {
                                email: valid_email,
                                password: valid_password
                            }
                        }
                    }.not_to change(User, :count)
                end

                it 'returns an unsuccessful registration response' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: valid_password
                        }
                    }

                    expect(response).to have_http_status(422)
                end

                it 'displays a duplicate email error message' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: valid_password
                        }
                    }

                    expect(registration_page).to have_content(
                        'An account with this email already exists'
                    )
                end

                it 'allows the user to enter a different email address' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: valid_password
                        }
                    }

                    expect(registration_page).to have_field(
                        'Email', disabled: false, readonly: false
                    )
                end
            end

            context 'when the email matches an existing email with different capitalization' do
                before do
                    User.create!(
                        email: valid_email,
                        password: valid_password
                    )
                end

                it 'does not create a duplicate account' do
                    expect {
                        post user_registration_path, params: {
                            user: {
                                email: valid_email.upcase,
                                password: valid_password
                            }
                        }
                    }.not_to change(User, :count)
                end

                it 'displays a duplicate email error message' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email.upcase,
                            password: valid_password
                        }
                    }

                    expect(registration_page).to have_content(
                        'An account with this email already exists'
                    )
                end
            end

            context 'when the password is missing' do
                it 'does not create a new account' do
                    expect {
                        post user_registration_path, params: {
                            user: {
                                email: valid_email,
                                password: ''
                            }
                        }
                    }.not_to change(User, :count)
                end

                it 'returns an unsuccessful registration response' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: ''
                        }
                    }

                    expect(response).to have_http_status(422)
                end

                it 'displays a missing password error message' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: ''
                        }
                    }

                    expect(registration_page).to have_content(
                        "Password can't be blank"
                    )
                end

                it 'does not authenticate a user after unsuccessful registration' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: ''
                        }
                    }

                    expect(warden.authenticated?(:user)).to be false
                end
            end

            context 'when the password is too short' do
                it 'does not create a new account' do
                    expect {
                        post user_registration_path, params: {
                            user: {
                                email: valid_email,
                                password: '1'
                            }
                        }
                    }.not_to change(User, :count)
                end

                it 'displays a minimum password length error message' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: '1'
                        }
                    }

                    expect(registration_page).to have_content(
                        'Password is too short.'
                    )
                end

                it 'preserves the submitted email address' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: '1'
                        }
                    }

                    expect(registration_page).to have_field(
                        'Email', with: valid_email
                    )
                end

                it 'does not repopulate the submitted password' do
                    post user_registration_path, params: {
                        user: {
                            email: valid_email,
                            password: '1'
                        }
                    }

                    password_field = registration_page.find_field(
                        'Password', type: 'password'
                    )

                    expect(password_field.value.to_s).to be_empty
                end
            end
        end
    end
end