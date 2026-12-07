require 'rails_helper'

RSpec.describe NotificationMailer, type: :mailer do
    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123',
            tier: 'pro'
        )
    end

    let(:first_event) do
        Event.new(
            user: user,
            event_name: 'Software Engineering Exam',
            event_time: Time.zone.parse(
                '2026-12-21 10:30 AM'
            )
        )
    end

    let(:second_event) do
        Event.new(
            user: user,
            event_name: 'Study Group',
            event_time: Time.zone.parse(
                '2026-12-23 1:30 PM'
            )
        )
    end

    let(:mail) do
        described_class.weekly_summary(
            user,
            [ first_event, second_event ]
        )
    end

    describe '#weekly_summary' do
        it 'addresses the email to the student' do
            expect(mail.to).to eq([ user.email ])
        end

        it 'identifies the email as a weekly schedule summary' do
            expect(mail.subject).to include('Weekly Schedule Summary')
        end

        it 'includes the names of upcoming events' do
            expect(mail.body.decoded).to include(
                'Software Engineering Exam',
                'Study Group'
            )
        end

        it 'includes the dates of upcoming events' do
            expect(mail.body.decoded).to include(
                '2026-12-21',
                '2026-12-23'
            )
        end

        it 'includes the times of upcoming events' do
            expect(mail.body.decoded).to include(
                '10:30 AM',
                '01:30 PM'
            )
        end
    end
end
