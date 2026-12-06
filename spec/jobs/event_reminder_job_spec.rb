require 'rails_helper'

RSpec.describe 'EventReminderJob', type: :job do
    include ActiveSupport::Testing::TimeHelpers
    include ActiveJob::TestHelper

    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:event) do
        Event.create!(
            user: user,
            event_name: 'Software Engineering Exam',
            event_time: 24.hours.from_now,
            location: '2 MTC',
            notifications_enabled: true
        )
    end

    around do |example|
        travel_to(Time.zone.local(2026, 12, 20, 10, 30)) do
            example.run
        end
    end

    before do
        ActionMailer::Base.deliveries.clear
    end

    after do
        ActionMailer::Base.deliveries.clear
    end

    describe '#perform' do
        it 'sends a reminder for an eligible event' do
            expect do
                EventReminderJob.perform_now(
                    event.id,
                    event.event_time
                )
            end.to change {
                ActionMailer::Base.deliveries.count
            }.by(1)

            expect(
                ActionMailer::Base.deliveries.last.to
            ).to eq([ user.email ])
        end

        it 'records a successfully delivered notification' do
            EventReminderJob.perform_now(
                event.id,
                event.event_time
            )

            notification = user.notifications.find_by(
                notification_type: 'event_reminder',
                status: 'sent'
            )

            expect(notification).not_to be_nil
            expect(notification.sent_at).to eq(Time.current)
        end

        it 'does not send a reminder when notifications are disabled' do
            event.update!(notifications_enabled: false)

            expect do
                EventReminderJob.perform_now(
                    event.id,
                    event.event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a reminder for a canceled event' do
            event.update!(status: 'canceled')

            expect do
                EventReminderJob.perform_now(
                    event.id,
                    event.event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a reminder for a deleted event' do
            event_id = event.id
            event_time = event.event_time

            event.destroy!

            expect do
                EventReminderJob.perform_now(
                    event_id,
                    event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a reminder before its scheduled time' do
            event.update!(event_time: 48.hours.from_now)

            expect do
                EventReminderJob.perform_now(
                    event.id,
                    event.event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send an outdated reminder for a rescheduled event' do
            original_event_time = event.event_time

            event.update!(event_time: 48.hours.from_now)

            expect do
                EventReminderJob.perform_now(
                    event.id,
                    original_event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not deliver the same reminder twice' do
            EventReminderJob.perform_now(
                event.id,
                event.event_time
            )

            expect do
                EventReminderJob.perform_now(
                    event.id,
                    event.event_time
                )
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end
    end
end
