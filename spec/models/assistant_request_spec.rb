require "rails_helper"

RSpec.describe "AssistantRequest", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }

  it "is valid with a known kind and status" do
    expect(AssistantRequest.new(user: user, kind: "cold_email", status: "answered")).to be_valid
  end

  it "rejects an unknown kind" do
    expect(AssistantRequest.new(user: user, kind: "essay", status: "answered")).not_to be_valid
  end

  it "rejects an unknown status" do
    expect(AssistantRequest.new(user: user, kind: "cold_email", status: "pending")).not_to be_valid
  end
end
