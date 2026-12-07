require "rails_helper"

RSpec.describe "ColdEmailRequest", type: :model do
  it "is valid with a name, role and purpose" do
    request = ColdEmailRequest.new(name: "Professor Smith", role: "Professor", purpose: "Ask about research")

    expect(request).to be_valid
  end

  it "needs a purpose" do
    request = ColdEmailRequest.new(name: "Professor Smith", role: "Professor", purpose: "")

    expect(request).not_to be_valid
    expect(request.errors.full_messages).to include("Purpose can't be blank")
  end
end
