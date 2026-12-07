require "rails_helper"

RSpec.describe User, type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }

  def use_assistant(status: "answered", at: Time.current)
    AssistantRequest.create!(user: user, kind: "cold_email", status: status, created_at: at)
  end

  it "gives a pro student 200 AI messages a month" do
    expect(user.ai_messages_left).to eq(200)
  end

  it "counts answered assistant requests from this month" do
    2.times { use_assistant }

    expect(user.ai_messages_left).to eq(198)
  end

  it "does not count failed requests or requests from last month" do
    use_assistant(status: "failed")
    use_assistant(at: 1.month.ago)

    expect(user.ai_messages_left).to eq(200)
  end

  it "blocks new AI messages after the limit is reached" do
    200.times { use_assistant }

    expect(user.can_send_ai_message?).to be(false)
  end
end
