require "rails_helper"

RSpec.describe "ProjectRecommendationRequest", type: :model do
  def upload(filename, content_type)
    Rack::Test::UploadedFile.new(Rails.root.join("features/fixtures", filename), content_type)
  end

  def request_with(**attributes)
    ProjectRecommendationRequest.new(**attributes)
  end

  it "is valid with only skills" do
    expect(request_with(skills: "Ruby, SQL")).to be_valid
  end

  it "is valid with only a PDF resume" do
    expect(request_with(resume: upload("resume.pdf", "application/pdf"))).to be_valid
  end

  it "needs a resume or skills" do
    request = request_with(skills: "   ")

    expect(request).not_to be_valid
    expect(request.errors.full_messages).to include("Please upload a resume or enter your skills")
  end

  it "rejects a resume that is not a PDF" do
    request = request_with(resume: upload("notes.txt", "text/plain"))

    expect(request).not_to be_valid
    expect(request.errors.full_messages).to include("Resume must be a PDF file")
  end
end
