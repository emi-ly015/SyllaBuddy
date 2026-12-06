require 'rails_helper'

RSpec.describe 'PrivateMessage', type: :model do
    include ActiveJob::TestHelper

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

    let(:message) do
        PrivateMessage.new(
            sender: sender,
            recipient: recipient,
            content: 'Hello.'
        )
    end

    describe 'associations' do
        it 'belongs to a sender' do
            message.save!

            expect(message.reload.sender).to eq(sender)
        end

        it 'belongs to a recipient' do
            message.save!

            expect(message.reload.recipient).to eq(recipient)
        end
    end

    describe 'validations' do
        it 'is valid with a sender, recipient, and content' do
            expect(message).to be_valid
        end

        it 'is invalid without a sender' do
            message.sender = nil

            expect(message).not_to be_valid
            expect(message.errors[:sender]).not_to be_empty
        end

        it 'is invalid without a recipient' do
            message.recipient = nil

            expect(message).not_to be_valid
            expect(message.errors[:recipient]).not_to be_empty
        end

        it 'is invalid without content' do
            message.content = ''

            expect(message).not_to be_valid
            expect(message.errors[:content]).not_to be_empty
        end

        it 'is invalid when content contains only whitespace' do
            message.content = '   '

            expect(message).not_to be_valid
            expect(message.errors[:content]).not_to be_empty
        end
    end

    describe 'notification scheduling' do
        it 'schedules a notification when a message is created' do
            expect do
                message.save!
            end.to have_enqueued_job(
                PrivateMessageNotificationJob
            ).exactly(:once)

            expect(PrivateMessageNotificationJob).to have_been_enqueued
                .with(message.id)
        end

        it 'does not schedule a notification for an invalid message' do
            message.content = ''

            expect do
                expect(message.save).to be false
            end.not_to have_enqueued_job(
                PrivateMessageNotificationJob
            )
        end

        it 'does not schedule another notification when a message is updated' do
            message.save!

            expect do
                message.update!(content: 'Updated message.')
            end.not_to have_enqueued_job(
                PrivateMessageNotificationJob
            )
        end
    end
end
