require 'rails_helper'

RSpec.describe User, type: :model do
    let(:user) do
        described_class.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:other_user) do
        described_class.create!(
            email: 'other@nyu.edu',
            password: 'password123'
        )
    end

    let(:week_start) do
        Date.new(2026, 12, 21)
    end

    def create_event(owner, name, time, status: 'active')
        owner.events.create!(
            event_name: name,
            event_time: Time.zone.parse(time),
            status: status
        )
    end

    describe '#events_for_week' do
        it 'returns events scheduled during the specified week' do
            event = create_event(
                user,
                'Software Engineering Exam',
                '2026-12-21 10:30 AM'
            )

            expect(
                user.events_for_week(week_start)
            ).to include(event)
        end

        it 'excludes events outside the specified week' do
            create_event(
                user,
                'Previous Event',
                '2026-12-20 11:59 PM'
            )

            create_event(
                user,
                'Future Event',
                '2026-12-28 12:00 AM'
            )

            expect(
                user.events_for_week(week_start)
            ).to be_empty
        end

        it 'includes events at the beginning and end of the week' do
             first_event = create_event(
                user,
                'Monday Event',
                '2026-12-21 12:00 AM'
            )

            last_event = create_event(
                user,
                'Sunday Event',
                '2026-12-27 11:59 PM'
            )

            expect(
                user.events_for_week(week_start)
            ).to contain_exactly(first_event, last_event)
        end

        it 'excludes events belonging to another user' do
            create_event(
                other_user,
                'Private Event',
                '2026-12-22 10:00 AM'
            )

            expect(
                user.events_for_week(week_start)
            ).to be_empty
        end

        it 'excludes canceled events' do
            create_event(
                user,
                'Canceled Meeting',
                '2026-12-22 10:00 AM',
                status: 'canceled'
            )

            expect(
                user.events_for_week(week_start)
            ).to be_empty
        end

        it 'returns events in chronological order' do
            later_event = create_event(
                user,
                'Study Group',
                '2026-12-23 1:30 PM'
            )

            earlier_event = create_event(
                user,
                'Software Engineering Exam',
                '2026-12-21 10:30 AM'
            )

            expect(
                user.events_for_week(week_start).to_a
            ).to eq([ earlier_event, later_event ])
        end

        it 'returns an empty collection when no events exist' do
            expect(
                user.events_for_week(week_start)
            ).to be_empty
        end
    end
end
