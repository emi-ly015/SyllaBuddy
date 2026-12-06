require 'rails_helper'

RSpec.describe 'Private messages', type: :request do
    include Devise::Test::IntegrationHelpers

    let(:sender) do
        User.create!(
            email: 'sender@nyu.edu',
            password: 'password123',
            first_name: 'sender_name'
        )
    end

    let(:recipient) do
        User.create!(
            email: 'recipient@nyu.edu',
            password: 'password123',
            message_email_notifications_enabled: true
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other@nyu.edu',
            password: 'password123'
        )
    end

    let(:message) do
        PrivateMessage.create!(
            sender: sender,
            recipient: recipient,
            content: 'Hello.'
        )
    end

    describe 'GET /private_messages/:id' do
        it 'allows the recipient to view their message' do
            sign_in recipient

            get "/private_messages/#{message.id}"

            expect(response).to have_http_status(:ok)
            expect(response.body).to include(message.content)
        end

        it 'allows the sender to view their sent message' do
            sign_in sender

            get "/private_messages/#{message.id}"

            expect(response).to have_http_status(:ok)
            expect(response.body).to include(message.content)
        end

        it 'displays the sender name' do
            sign_in recipient

            get "/private_messages/#{message.id}"

            expect(response).to have_http_status(:ok)
            expect(response.body).to include(sender.first_name)
        end

        it 'allows the recipient to view a message when email notifications are disabled' do
            recipient.update!(
                message_email_notifications_enabled: false
            )

            sign_in recipient

            get "/private_messages/#{message.id}"

            expect(response).to have_http_status(:ok)
            expect(response.body).to include(message.content)
        end

        it 'prevents unauthenticated users from viewing messages' do
            get "/private_messages/#{message.id}"

            expect(response).to redirect_to(new_user_session_path)
            expect(response.body).not_to include(message.content)
        end

        it 'prevents unrelated users from viewing private messages' do
            sign_in other_user

            get "/private_messages/#{message.id}"

            expect(response).to have_http_status(:not_found)
            expect(response.body).not_to include(message.content)
        end

        it 'indicates when a previously notified message has been deleted' do
            message_id = message.id

            recipient.notifications.create!(
                notification_type: 'private_message',
                message_id: message_id,
                status: 'sent',
                sent_at: Time.current
            )

            message.destroy!

            sign_in recipient

            get "/private_messages/#{message_id}"

            expect(response).to have_http_status(:ok)

            expect(response.body).to include(
                'This message has been deleted.'
            )

            expect(response.body).not_to include(message.content)
        end

        it 'does not disclose deleted messages to unrelated users' do
            message_id = message.id

            recipient.notifications.create!(
                notification_type: 'private_message',
                message_id: message_id,
                status: 'sent',
                sent_at: Time.current
            )

            message.destroy!

            sign_in other_user

            get "/private_messages/#{message_id}"

            expect(response).to have_http_status(:not_found)

            expect(response.body).not_to include(
                'This message has been deleted.'
            )
        end

        it 'returns not found for a nonexistent message' do
            sign_in recipient

            get '/private_messages/-1'

            expect(response).to have_http_status(:not_found)

            expect(response.body).not_to include(
                'This message has been deleted.'
            )
        end
    end
end
