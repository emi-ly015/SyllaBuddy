require "rails_helper"

RSpec.describe "MindMap", type: :model do
  let(:user) { User.create!(first_name: "Test", last_name: "Student", email: "pro@nyu.edu", password: "password123", tier: "pro") }

  it "belongs to a student" do
    expect(MindMap.new(data: { courses: [], links: [] })).not_to be_valid
  end

  it "reads the courses and links back from its data" do
    mind_map = MindMap.create!(
      user: user,
      data: { courses: [ { course: "CS-UY 4513", concepts: [ "Agile", "Rails" ] } ], links: [ { from: "Rails", to: "Trees" } ] }
    )

    mind_map.reload

    expect(mind_map.courses).to eq([ { "course" => "CS-UY 4513", "concepts" => [ "Agile", "Rails" ] } ])
    expect(mind_map.links).to eq([ { "from" => "Rails", "to" => "Trees" } ])
  end
end
