require "rails_helper"

RSpec.describe "CareerAssistant.draft_cold_email", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }
  let(:request) { ColdEmailRequest.new(name: "Professor Smith", role: "Professor", purpose: "Ask about research") }
  let(:draft) { { subject: "Research Opportunity", body: "Dear Professor Smith," } }

  after { CareerAssistant.client = nil }

  it "sends the recipient and purpose to the assistant and returns the draft" do
    CareerAssistant.client = double("career assistant client", draft_cold_email: draft)

    expect(CareerAssistant.draft_cold_email(user, request)).to eq(draft)
    expect(CareerAssistant.client).to have_received(:draft_cold_email).with(name: "Professor Smith", role: "Professor", purpose: "Ask about research")
  end

  it "counts an answered request toward my monthly AI messages" do
    CareerAssistant.client = double("career assistant client", draft_cold_email: draft)

    expect { CareerAssistant.draft_cold_email(user, request) }.to change { user.ai_messages_left }.by(-1)
  end

  it "records a failed request and raises an error when the assistant fails" do
    client = double("career assistant client")
    allow(client).to receive(:draft_cold_email).and_raise(StandardError)
    CareerAssistant.client = client

    expect { CareerAssistant.draft_cold_email(user, request) }.to raise_error(CareerAssistant::Error)
    expect(AssistantRequest.last.status).to eq("failed")
    expect(user.ai_messages_left).to eq(200)
  end
end
