require "rails_helper"

RSpec.describe "CareerAssistant.build_mind_map", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }
  let(:software) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:architecture) { Course.create!(course_code: "CS-UY 2214", course_name: "Computer Architecture") }
  let(:response) do
    {
      courses: [ { course: "CS-UY 4513", concepts: [ "Agile", "Testing", "Rails" ] } ],
      links: [ { from: "Rails", to: "Testing" } ]
    }
  end
  let(:client) { double("career assistant client", build_mind_map: response) }

  before do
    CareerAssistant.client = client
    Enrollment.create!(user: user, course: software)
    Enrollment.create!(user: user, course: architecture)
    Syllabus.create!(
      user: user,
      course: software,
      status: "completed",
      file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" }
    )
  end

  after { CareerAssistant.client = nil }

  it "sends my courses and whether each one has a completed syllabus" do
    CareerAssistant.build_mind_map(user)

    expect(client).to have_received(:build_mind_map).with(
      courses: [ { course: "CS-UY 4513", has_syllabus: true }, { course: "CS-UY 2214", has_syllabus: false } ]
    )
  end

  it "keeps a course on the map even when the assistant found no concepts for it" do
    mind_map = CareerAssistant.build_mind_map(user)

    expect(mind_map.courses).to eq([
      { "course" => "CS-UY 4513", "concepts" => [ "Agile", "Testing", "Rails" ], "has_syllabus" => true },
      { "course" => "CS-UY 2214", "concepts" => [], "has_syllabus" => false }
    ])
    expect(mind_map.links).to eq([ { "from" => "Rails", "to" => "Testing" } ])
  end

  it "replaces my old mind map when I build it again" do
    MindMap.create!(user: user, data: { courses: [], links: [] })

    expect { CareerAssistant.build_mind_map(user) }.not_to change(MindMap, :count)
    expect(user.reload.mind_map.courses.size).to eq(2)
  end
end
