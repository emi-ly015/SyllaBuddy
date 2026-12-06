require 'rails_helper'

RSpec.describe 'WeeklySummaryJob', type: :job do
    include ActiveSupport::Testing::TimeHelpers
    include ActiveJob::TestHelper

    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123',
            tier: 'pro',
            weekly_summaries_enabled: true
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other@nyu.edu',
            password: 'password123',
            tier: 'pro',
            weekly_summaries_enabled: true
        )
    end

    let(:event) do
        user.events.create!(
            event_name: 'Software Engineering Exam',
            event_time: Time.zone.parse(
                '2026-12-21 10:30 AM'
            )
        )
    end

    around do |example|
        travel_to(
            Time.zone.local(2026, 12, 20, 8, 0)
        ) do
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
        it 'sends a weekly summary to an eligible Pro user' do
            event

            expect do
                WeeklySummaryJob.perform_now
            end.to change {
                ActionMailer::Base.deliveries.count
            }.by(1)

            expect(
                ActionMailer::Base.deliveries.last.to
            ).to eq([ user.email ])
        end

        it 'records a successfully delivered weekly summary' do
            event

            WeeklySummaryJob.perform_now

            notification = user.notifications.find_by(
                notification_type: 'weekly_summary',
                status: 'sent'
            )

            expect(notification).not_to be_nil
            expect(notification.sent_at).to eq(Time.current)
        end

        it 'does not send a summary to a Free user' do
            event
            user.update!(tier: 'free')

            expect do
                WeeklySummaryJob.perform_now
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a summary when the preference is disabled' do
            event
            user.update!(weekly_summaries_enabled: false)

            expect do
                WeeklySummaryJob.perform_now
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a summary when no upcoming events exist' do
            user

            expect do
                WeeklySummaryJob.perform_now
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not send a summary when all upcoming events are canceled' do
            event.update!(status: 'canceled')

            expect do
                WeeklySummaryJob.perform_now
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end

        it 'does not include events outside the upcoming week' do
            event

            user.events.create!(
                event_name: 'Future Exam',
                event_time: Time.zone.parse(
                    '2026-12-28 10:30 AM'
                )
            )

            WeeklySummaryJob.perform_now

            email = ActionMailer::Base.deliveries.last

            expect(email.body.decoded).to include(
                'Software Engineering Exam'
            )

            expect(email.body.decoded).not_to include(
                'Future Exam'
            )
        end

        it 'sends each student only their own schedule' do
            event

            other_user.events.create!(
                event_name: 'Private Study Session',
                event_time: Time.zone.parse(
                    '2026-12-22 2:00 PM'
                )
            )

            WeeklySummaryJob.perform_now

            expect(
                ActionMailer::Base.deliveries.count
            ).to eq(2)

            user_email = ActionMailer::Base.deliveries.find do |email|
                email.to.include?(user.email)
            end

            other_email = ActionMailer::Base.deliveries.find do |email|
                email.to.include?(other_user.email)
            end

            expect(user_email.body.decoded).to include(
                'Software Engineering Exam'
            )

            expect(user_email.body.decoded).not_to include(
                'Private Study Session'
            )

            expect(other_email.body.decoded).to include(
                'Private Study Session'
            )

            expect(other_email.body.decoded).not_to include(
                'Software Engineering Exam'
            )
        end

        it 'does not deliver the same weekly summary twice' do
            event

            WeeklySummaryJob.perform_now

            expect do
                WeeklySummaryJob.perform_now
            end.not_to change {
                ActionMailer::Base.deliveries.count
            }
        end
    end
end
