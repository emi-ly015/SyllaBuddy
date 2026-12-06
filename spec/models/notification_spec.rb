require 'rails_helper'

RSpec.describe 'Notification model', type: :model do
    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:notification) do
        Notification.new(
            user: user,
            notification_type: 'event_reminder'
        )
    end

    describe 'associations' do
        it 'belongs to a user' do
            association = Notification.reflect_on_association(:user)

            expect(association.macro).to eq(:belongs_to)
        end

        it 'requires a user' do
            notification.user = nil

            expect(notification).not_to be_valid
            expect(notification.errors[:user]).not_to be_empty
        end
    end

    describe 'notification type' do
        it 'requires a notification type' do
            notification.notification_type = nil

            expect(notification).not_to be_valid
            expect(notification.errors[:notification_type]).not_to be_empty
        end

        it 'accepts supported notification types' do
            %w[event_reminder weekly_summary private_message].each do |type|
                notification.notification_type = type

                expect(notification).to be_valid
            end
        end

        it 'rejects unsupported notification types' do
            notification.notification_type = 'invalid_type'

            expect(notification).not_to be_valid
            expect(notification.errors[:notification_type]).not_to be_empty
        end
    end

    describe 'delivery status' do
        it 'defaults to pending' do
            expect(notification.status).to eq('pending')
        end

        it 'accepts supported delivery statuses' do
            %w[pending sent failed].each do |status|
                notification.status = status

                expect(notification).to be_valid
            end
        end

        it 'rejects an unsupported delivery status' do
            notification.status = 'invalid_status'

            expect(notification).not_to be_valid
            expect(notification.errors[:status]).not_to be_empty
        end

        it 'requires a delivery status' do
            notification.status = nil

            expect(notification).not_to be_valid
            expect(notification.errors[:status]).not_to be_empty
        end
    end

    describe 'persistence' do
        it 'persists a valid notification' do
            notification.save!

            expect(notification.reload.user).to eq(user)
            expect(notification.notification_type).to eq('event_reminder')
            expect(notification.status).to eq('pending')
        end

        it 'does not have a sent timestamp by default' do
            expect(notification.sent_at).to be_nil
        end

        it 'persists a sent timestamp' do
            sent_time = Time.current.change(usec: 0)

            notification.update!(
                status: 'sent',
                sent_at: sent_time
            )

            expect(notification.reload.sent_at).to eq(sent_time)
        end
    end
end