require 'rails_helper'

RSpec.describe 'PrivateMessageNotificationJob', type: :job do
    include ActiveJob::TestHelper
    include ActiveSupport::Testing::TimeHelpers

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
            tier: 'free',
            message_email_notifications_enabled: true
        )
    end

    let(:message) do
        PrivateMessage.create!(
            sender: sender,
            recipient: recipient,
            content: 'Hello'
        )
    end

    before do
        ActionMailer::Base.deliveries.clear
    end

    after do
        ActionMailer::Base.deliveries.clear
    end

    describe '#perform' do
        it 'sends an email when the recipient has notifications enabled' do
            message

            expect do
                PrivateMessageNotificationJob.perform_now(message.id)
            end.to change {
                ActionMailer::Base.deliveries.count
            }.by(1)

            expect(
                ActionMailer::Base.deliveries.last.to
            ).to eq([ recipient.email ])
        end

        it 'records a successfully delivered notification' do
            message

            freeze_time do
                PrivateMessageNotificationJob.perform_now(message.id)

                notification = recipient.notifications.find_by(
                    notification_type: 'private_message',
                    message_id: message.id
                )

                expect(notification).not_to be_nil
                expect(notification.status).to eq('sent')
                expect(notification.sent_at).to eq(Time.current)
            end
        end

        it 'does not send an email when notifications are disabled' do
            message

            recipient.update!(
                message_email_notifications_enabled: false
            )

            expect do
                PrivateMessageNotificationJob.perform_now(message.id)
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'preserves the message when notifications are disabled' do
            recipient.update!(
                message_email_notifications_enabled: false
            )

            message

            PrivateMessageNotificationJob.perform_now(message.id)

            expect(
                PrivateMessage.exists?(message.id)
            ).to be true

            expect(message.reload.content).to eq('Hello')
        end

        it 'does not send an email for a deleted message' do
            message_id = message.id

            message.destroy!

            expect do
                PrivateMessageNotificationJob.perform_now(message_id)
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send an email for a nonexistent message' do
            expect do
                PrivateMessageNotificationJob.perform_now(-1)
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not deliver the same notification twice' do
            message

            PrivateMessageNotificationJob.perform_now(message.id)

            expect do
                PrivateMessageNotificationJob.perform_now(message.id)
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }

            expect(
                recipient.notifications.where(
                    notification_type: 'private_message',
                    message_id: message.id
                ).count
            ).to eq(1)
        end

        it 'sends separate notifications for different messages' do
            message

            second_message = PrivateMessage.create!(
                sender: sender,
                recipient: recipient,
                content: 'How are you?'
            )

            expect do
                PrivateMessageNotificationJob.perform_now(message.id)

                PrivateMessageNotificationJob.perform_now(
                    second_message.id
                )
            end.to change {
                ActionMailer::Base.deliveries.count
            }.by(2)
        end

        it 'preserves the notification record after the message is deleted' do
            message

            PrivateMessageNotificationJob.perform_now(message.id)

            notification = recipient.notifications.find_by!(
                notification_type: 'private_message',
                message_id: message.id
            )

            message.destroy!

            expect(
                Notification.exists?(notification.id)
            ).to be true
        end
    end
end
