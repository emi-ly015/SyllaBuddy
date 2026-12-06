require 'rails_helper'

RSpec.describe 'NotificationMailer', type: :mailer do
    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:event) do
        Event.new(
            user: user,
            event_name: 'Software Engineering Exam',
            event_time: Time.zone.parse('2026-12-21 10:30 AM'),
            location: '2 MTC',
            notifications_enabled: true
        )
    end

    let(:mail) do
        NotificationMailer.event_reminder(event)
    end

    describe '#event_reminder' do
        it 'addresses the email to the event owner' do
            expect(mail.to).to eq([ user.email ])
        end

        it 'identifies the event in the subject' do
            expect(mail.subject).to include(event.event_name)
        end

        it 'includes the event details in the email body' do
            expect(mail.body.decoded).to include(
                'Software Engineering Exam',
                '2026-12-21',
                '10:30 AM',
                '2 MTC'
            )
        end

        it 'generates a reminder for an event without a location' do
            event.location = nil

            expect(mail.body.decoded).to include(
                'Software Engineering Exam',
                '2026-12-21',
                '10:30 AM'
            )
        end
    end
end
