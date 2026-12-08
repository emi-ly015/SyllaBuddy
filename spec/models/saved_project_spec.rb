require "rails_helper"

RSpec.describe "SavedProject", type: :model do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123", tier: "pro") }

  it "is valid with a title, description and skills" do
    project = SavedProject.new(user: user, title: "Chat App", description: "A chat app", skills: "Ruby, Rails")

    expect(project).to be_valid
  end

  it "requires a title" do
    project = SavedProject.new(user: user, description: "A chat app", skills: "Ruby")

    expect(project).not_to be_valid
  end

  it "belongs to a student" do
    project = SavedProject.new(title: "Chat App", description: "A chat app", skills: "Ruby")

    expect(project).not_to be_valid
  end

  it "splits its skills into a list" do
    project = SavedProject.new(skills: "React, PostgreSQL ,  Ruby")

    expect(project.skill_list).to eq([ "React", "PostgreSQL", "Ruby" ])
  end

  it "only lists a student's own saved projects" do
    other = User.create!(first_name: "Other", last_name: "Student", email: "other@nyu.edu", password: "password123", tier: "pro")
    mine = SavedProject.create!(user: user, title: "Budget Tracker", description: "Tracks spending", skills: "React")
    SavedProject.create!(user: other, title: "Chat App", description: "A chat app", skills: "Ruby")

    expect(user.saved_projects).to eq([ mine ])
  end
end
