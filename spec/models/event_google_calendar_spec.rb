require 'rails_helper'

RSpec.describe Event, type: :model do
    let(:user) do
        User.create!(
            email: 'calendar-student@nyu.edu',
            password: 'password123'
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other-student@nyu.edu',
            password: 'password123'
        )
    end

    let(:event_attributes) do
        {
            user: user,
            event_name: 'Software Engineering Exam',
            event_type: 'exam',
            event_time: Time.zone.local(2026, 12, 21, 10, 30),
            location: '2 MTC'
        }
    end

    describe 'Google Calendar synchronization' do
        it 'allows an event without a Google Calendar event ID' do
            event = Event.create!(event_attributes)

            expect(event.google_calendar_event_id).to be_nil
        end

        it 'stores the corresponding Google Calendar event ID' do
            event = Event.create!(
                event_attributes.merge(google_calendar_event_id: 'google_event_123')
            )
            expect(event.reload.google_calendar_event_id).to eq('google_event_123')
        end

        it 'recognizes an event that has not been synchronized' do
            event = Event.create!(event_attributes)

            expect(event.google_calendar_synced?).to be false
        end

        it 'recognizes an event that has been synchronized' do
            event = Event.create!(event_attributes.merge(google_calendar_event_id: 'google_event_123'))
            
            expect(event.google_calendar_synced?).to be true
        end

        it 'prevents duplicate Google Calendar event IDs for the same user' do
            Event.create!(event_attributes.merge(google_calendar_event_id: 'google_event_123'))

            duplicate = Event.new(event_attributes.merge(google_calendar_event_id: 'google_event_123'))
            expect(duplicate).not_to be_valid
            expect(duplicate.errors[:google_calendar_event_id]).to be_present
        end

        it 'allows different users to have the same Google Calendar event ID' do
            Event.create!(event_attributes.merge(google_calendar_event_id: 'google_event_123'))

            other_event = Event.new(event_attributes.merge(user: other_user, 
                google_calendar_event_id: 'google_event_123'))
            
            expect(other_event).to be_valid
        end

        it 'allows multiple unsynchronized events for the same user' do
            Event.create!(event_attributes)

            another_event = Event.new(event_attributes)

            expect(another_event).to be_valid
        end

        it 'enforces Google Calendar event ID uniqueness at the database level' do
            index = ActiveRecord::Base.connection.indexes(:events).find do |candidate|
                candidate.columns == [
                    'user_id',
                    'google_calendar_event_id'
                ]
            end

            expect(index).not_to be_nil
            expect(index.unique).to be true
        end
    end
end