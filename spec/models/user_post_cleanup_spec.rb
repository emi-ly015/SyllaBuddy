require "rails_helper"

RSpec.describe User, type: :model do
  let(:user) do
    User.create!(
      first_name: "Alice", last_name: "Smith",
      email: "alice@nyu.edu", password: "password123"
    )
  end

  it "removes the user's posts when the user is deleted" do
    post = Post.create!(
      user: user, content: "Study notes",
      visibility: "public"
    )

    user.destroy!

    expect(Post.exists?(post.id)).to be(false)
  end

  it "removes comments when their post is deleted" do
    post = Post.create!(
      user: user, content: "Study notes",
      visibility: "public"
    )

    comment = Comment.create!(
      user: user, post: post, content: "Thanks!"
    )

    post.destroy!

    expect(Comment.exists?(comment.id)).to be(false)
  end
end
