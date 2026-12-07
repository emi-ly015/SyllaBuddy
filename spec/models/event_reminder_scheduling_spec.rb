require 'rails_helper'

RSpec.describe Event, type: :model do
    include ActiveJob::TestHelper
    include ActiveSupport::Testing::TimeHelpers

    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:event) do
        described_class.new(
            user: user,
            event_name: 'Software Engineering Exam',
            event_time: 3.days.from_now,
            location: '2 MTC',
            notifications_enabled: true
        )
    end

    around do |example|
        travel_to(Time.zone.local(2026, 12, 18, 10, 30)) do
            example.run
        end
    end

    describe 'event ownership' do
        it 'belongs to a user' do
            association = described_class.reflect_on_association(:user)

            expect(association&.macro).to eq(:belongs_to)
        end

        it 'allows a user to access their events' do
            event.save!

            expect(user.events).to include(event)
        end
    end

    describe 'reminder scheduling' do
        it 'schedules a reminder 24 hours before an eligible event' do
            expect do
                event.save!
            end.to have_enqueued_job(EventReminderJob)
                .with { |event_id, event_time|
                    expect(event_id).to eq(event.id)
                    expect(event_time).to eq(event.event_time)
                }
                .at(event.event_time - 24.hours)
        end

        it 'does not schedule a reminder when notifications are disabled' do
            event.notifications_enabled = false

            expect do
                event.save!
            end.not_to have_enqueued_job(EventReminderJob)
        end

        it 'does not schedule a reminder for a canceled event' do
            event.status = 'canceled'

            expect do
                event.save!
            end.not_to have_enqueued_job(EventReminderJob)
        end

        it 'schedules a reminder when notifications are enabled' do
            event.notifications_enabled = false
            event.save!

            expect do
                event.update!(notifications_enabled: true)
            end.to have_enqueued_job(EventReminderJob)
                .with(event.id, event.event_time)
                .at(event.event_time - 24.hours)
        end

        it 'schedules a new reminder when the event time changes' do
            event.save!
            new_event_time = 5.days.from_now

            expect do
                event.update!(event_time: new_event_time)
            end.to have_enqueued_job(EventReminderJob)
                .with(event.id, new_event_time)
                .at(new_event_time - 24.hours)
        end

        it 'does not schedule another reminder for unrelated changes' do
            event.save!

            expect do
                event.update!(location: '6 MTC')
            end.not_to have_enqueued_job(EventReminderJob)
        end
    end
end
