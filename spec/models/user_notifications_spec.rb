require 'rails_helper'

RSpec.describe User, type: :model do
    let(:user) do
        User.new(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    describe 'notification associations' do
        it 'has many notifications' do
            association = User.reflect_on_association(:notifications)

            expect(association&.macro).to eq(:has_many)
        end
    end

    describe 'subscription tier' do
        it 'defaults to the free tier' do
            expect(user.tier).to eq('free')
        end

        it 'accepts supported subscription tiers' do
            %w[free pro].each do |tier|
                user.tier = tier

                expect(user).to be_valid
            end
        end

        it 'rejects an unsupported subscription tier' do
            user.tier = 'invalid_tier'

            expect(user).not_to be_valid
            expect(user.errors[:tier]).not_to be_empty
        end

        it 'requires a subscription tier' do
            user.tier = nil

            expect(user).not_to be_valid
            expect(user.errors[:tier]).not_to be_empty
        end
    end

    describe 'notification preferences' do
        it 'disables weekly summaries by default' do
            expect(user.weekly_summaries_enabled).to be false
        end

        it 'disables private message email notifications by default' do
            expect(user.message_email_notifications_enabled).to be false
        end

        it 'persists notification preferences' do
            user.assign_attributes(
                tier: 'pro',
                weekly_summaries_enabled: true,
                message_email_notifications_enabled: true
            )

            user.save!
            user.reload

            expect(user.weekly_summaries_enabled).to be true
            expect(user.message_email_notifications_enabled).to be true
        end
    end

    describe 'weekly summary eligibility' do
        it 'allows pro users to access weekly summaries' do
            user.tier = 'pro'

            expect(user.can?(:weekly_summary)).to be true
        end

        it 'prevents free users from accessing weekly summaries' do
            user.tier = 'free'

            expect(user.can?(:weekly_summary)).to be false
        end

        it 'removes weekly summary eligibility after downgrading' do
            user.tier = 'pro'

            expect(user.can?(:weekly_summary)).to be true

            user.tier = 'free'

            expect(user.can?(:weekly_summary)).to be false
        end
    end
end
