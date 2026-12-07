require 'rails_helper'

RSpec.describe Event, type: :model do
    let(:event) do
        Event.new(
            event_name: 'Software Engineering Exam',
            event_time: 2.days.from_now,
            location: '2 MTC'
        )
    end

    describe 'notification preferences' do
        it 'stores notifications_enabled as a boolean' do
            expect(
                Event.type_for_attribute('notifications_enabled').type
            ).to eq(:boolean)
        end

        it 'disables notifications by default' do
            expect(event.notifications_enabled).to be false
        end

        it 'allows notifications to be enabled' do
            event.notifications_enabled = true

            expect(event.notifications_enabled).to be true
        end

        it 'allows notifications to be disabled' do
            event.notifications_enabled = false

            expect(event.notifications_enabled).to be false
        end
    end

    describe 'event status' do
        it 'defaults to an active event' do
            expect(event.status).to eq('active')
        end

        it 'supports canceled events' do
            event.status = 'canceled'

            expect(event.status).to eq('canceled')
        end
    end

    describe '#reminder_eligible?' do
        it 'allows reminders for active events with notifications enabled' do
            event.notifications_enabled = true
            event.status = 'active'

            expect(event.reminder_eligible?).to be true
        end

        it 'prevents reminders when notifications are disabled' do
            event.notifications_enabled = false
            event.status = 'active'

            expect(event.reminder_eligible?).to be false
        end

        it 'prevents reminders for canceled events' do
            event.notifications_enabled = true
            event.status = 'canceled'

            expect(event.reminder_eligible?).to be false
        end
    end
end
