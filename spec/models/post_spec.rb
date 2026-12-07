require "rails_helper"

RSpec.describe Post, type: :model do
  let(:user) do
    User.create!(
      first_name: "Alice",
      last_name: "Smith",
      email: "alice@nyu.edu",
      password: "password123"
    )
  end

  it "allows a valid public post" do
    post = Post.new(
      user: user,
      content: "Study notes",
      visibility: "public"
    )

    expect(post).to be_valid
  end

  it "allows a valid private post" do
    post = Post.new(
      user: user,
      content: "Private study notes",
      visibility: "private"
    )

    expect(post).to be_valid
  end

  it "rejects an empty post" do
    post = Post.new(
      user: user,
      content: "",
      visibility: "public"
    )

    expect(post).not_to be_valid
  end

  it "rejects an invalid visibility" do
    post = Post.new(
      user: user,
      content: "Study notes",
      visibility: "invalid"
    )

    expect(post).not_to be_valid
  end
end
