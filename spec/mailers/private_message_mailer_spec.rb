require 'rails_helper'

RSpec.describe NotificationMailer, type: :mailer do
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

    let(:mail) do
        described_class.private_message(message)
    end

    describe '#private_message' do
        it 'sends the email to the recipient' do
            expect(mail.to).to eq([ recipient.email ])
        end

        it 'includes the expected subject' do
            expect(mail.subject).to eq('New Private Message')
        end

        it 'includes the sender name' do
            expect(mail.body.decoded).to include(sender.first_name)
        end

        it 'indicates that a new message has been received' do
            expect(mail.body.decoded).to include('You have received a new message')
        end

        it 'includes a link to view the private message' do
            message_url = Rails.application.routes.url_helpers
                .private_message_url(
                    message,
                    host: 'example.com'
                )

            expect(mail.body.decoded).to include(message_url)
            expect(mail.body.decoded).to include('View message')
        end

        it 'does not expose the private message content in the email' do
            expect(mail.body.decoded).not_to include(message.content)
        end

        it 'identifies the sender when their first name is unavailable' do
            sender.update!(first_name: nil)

            expect(mail.body.decoded).to include(sender.email)
        end
    end
end
