require 'rails_helper'

RSpec.describe User, type: :model do
    let(:user) do
        User.create!(
            email: 'student@nyu.edu',
            password: 'password123'
        )
    end

    let(:other_user) do
        User.create!(
            email: 'other@nyu.edu',
            password: 'password123'
        )
    end

    let(:sent_message) do
        PrivateMessage.create!(
            sender: user,
            recipient: other_user,
            content: 'Hello.'
        )
    end

    let(:received_message) do
        PrivateMessage.create!(
            sender: other_user,
            recipient: user,
            content: 'How are you?'
        )
    end

    describe 'sent private messages' do
        it 'allows a user to access their sent messages' do
            expect(user.sent_private_messages).to include(sent_message)
        end

        it 'does not include messages received by the user' do
            expect(user.sent_private_messages).not_to include(received_message)
        end
    end

    describe 'received private messages' do
        it 'allows a user to access their received messages' do
            expect(user.received_private_messages).to include(received_message)
        end

        it 'does not include messages sent by the user' do
            expect(user.received_private_messages).not_to include(sent_message)
        end
    end
end
