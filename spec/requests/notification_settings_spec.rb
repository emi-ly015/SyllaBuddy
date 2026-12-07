require 'rails_helper'

RSpec.describe 'Notification settings', type: :request do
    include Devise::Test::IntegrationHelpers

    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123',
            tier: 'pro'
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other@nyu.edu',
            password: 'password123',
            tier: 'pro'
        )
    end

    describe 'GET /notifications/settings' do
        it 'displays notification settings to a signed-in user' do
            sign_in user

            get notifications_settings_path

            expect(response).to have_http_status(:ok)
            expect(response.body).to include('Notification Settings')
        end

        it 'displays the weekly summary option to a Pro user' do
            sign_in user

            get notifications_settings_path

            expect(response.body).to include('Enable weekly schedule summaries')
        end

        it 'indicates that weekly summaries require Pro for a Free user' do
            user.update!(tier: 'free')
            sign_in user

            get notifications_settings_path

            expect(response.body).to include('A Pro subscription is required')
        end

        it 'prevents an unauthenticated user from accessing settings' do
            get notifications_settings_path

            expect(response).to redirect_to(new_user_session_path)
        end
    end

    describe 'PATCH /notifications/settings' do
        it 'allows a Pro user to enable weekly schedule summaries' do
            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    weekly_summaries_enabled: true
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            expect(
                user.reload.weekly_summaries_enabled
            ).to be true
        end

        it 'allows a Pro user to disable weekly summaries' do
            user.update!(weekly_summaries_enabled: true)
            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    weekly_summaries_enabled: false
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            expect(
                user.reload.weekly_summaries_enabled
            ).to be false
        end

        it 'prevents a Free user from enabling weekly summaries' do
            user.update!(tier: 'free')
            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    weekly_summaries_enabled: true
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            follow_redirect!

            expect(response.body).to include('A Pro subscription is required')

            expect(
                user.reload.weekly_summaries_enabled
            ).to be false
        end

        it 'allows a user to enable private message email notifications' do
            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    message_email_notifications_enabled: true
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            expect(
                user.reload.message_email_notifications_enabled
            ).to be true
        end

        it 'allows a user to disable private message email notifications' do
            user.update!(
                message_email_notifications_enabled: true
            )

            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    message_email_notifications_enabled: false
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            expect(
                user.reload.message_email_notifications_enabled
            ).to be false
        end

        it 'prevents users from modifying another account' do
            sign_in user

            patch notifications_settings_path, params: {
                user_id: other_user.id,
                user: {
                    id: other_user.id,
                    weekly_summaries_enabled: true
                }
            }

            expect(
                other_user.reload.weekly_summaries_enabled
            ).to be false

            expect(
                user.reload.weekly_summaries_enabled
            ).to be true
        end

        it 'prevents users from changing their subscription tier' do
            user.update!(tier: 'free')
            sign_in user

            patch notifications_settings_path, params: {
                user: {
                    tier: 'pro',
                    weekly_summaries_enabled: true
                }
            }

            expect(response).to redirect_to(notifications_settings_path)

            expect(user.reload.tier).to eq('free')

            expect(
                user.weekly_summaries_enabled
            ).to be false
        end

        it 'prevents unauthenticated users from updating settings' do
            patch notifications_settings_path, params: {
                user_id: user.id,
                user: {
                    weekly_summaries_enabled: true
                }
            }

            expect(response).to redirect_to(new_user_session_path)

            expect(
                user.reload.weekly_summaries_enabled
            ).to be false
        end
    end
end
