require "rails_helper"

RSpec.describe "Cold emails", type: :request do
  let(:client) { double("career assistant client", draft_cold_email: { subject: "Research Opportunity", body: "Dear Professor Smith," }) }
  let(:email_params) { { cold_email_request: { name: "Professor Smith", role: "Professor", purpose: "Ask about research" } } }

  def student(tier)
    User.create!(first_name: "Test", last_name: "Student", email: "#{tier}@nyu.edu", password: "password123", tier: tier)
  end

  before { CareerAssistant.client = client }
  after { CareerAssistant.client = nil }

  describe "GET /assistant/cold_emails/new" do
    it "shows the form and how many AI messages I have left" do
      sign_in student("pro")

      get new_assistant_cold_email_path

      expect(response.body).to include("Recipient name", "Purpose", "Draft Email", "200 messages left this month")
    end

    it "sends a free student back to the assistant page" do
      sign_in student("free")

      get new_assistant_cold_email_path

      expect(response).to redirect_to(assistant_path)
    end
  end

  describe "POST /assistant/cold_emails" do
    it "shows the draft in editable fields with a Copy button" do
      sign_in student("pro")

      post assistant_cold_emails_path, params: email_params

      expect(response.body).to include("Research Opportunity", "Dear Professor Smith,", "Copy", "199 messages left this month")
    end

    it "shows an error without calling the assistant when the purpose is missing" do
      sign_in student("pro")

      post assistant_cold_emails_path, params: { cold_email_request: { name: "Professor Smith", role: "Professor", purpose: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Purpose can&#39;t be blank")
      expect(client).not_to have_received(:draft_cold_email)
    end

    it "blocks the request and shows the reset date when I reached the monthly limit" do
      user = student("pro")
      200.times { AssistantRequest.create!(user: user, kind: "cold_email", status: "answered") }
      sign_in user

      post assistant_cold_emails_path, params: email_params

      expect(response.body).to include("You have reached your monthly AI message limit", Date.current.next_month.beginning_of_month.strftime("%B %-d, %Y"))
      expect(client).not_to have_received(:draft_cold_email)
    end

    it "asks me to try again when the assistant fails" do
      allow(client).to receive(:draft_cold_email).and_raise(StandardError)
      sign_in student("pro")

      post assistant_cold_emails_path, params: email_params

      expect(response.body).to include("The assistant could not respond. Please try again.")
    end
  end
end
