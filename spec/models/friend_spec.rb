require "rails_helper"

RSpec.describe Friend, type: :model do
  let(:sender)    { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:recipient) { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }

  describe "associations" do
    it "belongs to the sender as user and the recipient as friend" do
      request = Friend.new(user: sender, friend: recipient)

      expect(request.user).to eq(sender)
      expect(request.friend).to eq(recipient)
    end
  end

  describe "defaults" do
    it "starts as pending" do
      expect(Friend.new(user: sender, friend: recipient).status).to eq("pending")
    end
  end

  describe "validations" do
    it "is valid with two different students" do
      expect(Friend.new(user: sender, friend: recipient)).to be_valid
    end

    it "rejects a request to yourself" do
      request = Friend.new(user: sender, friend: sender)

      expect(request).not_to be_valid
      expect(request.errors[:friend_id]).to include("You cannot send a friend request to yourself.")
    end

    it "rejects a duplicate request in the same direction" do
      Friend.create!(user: sender, friend: recipient)

      expect(Friend.new(user: sender, friend: recipient)).not_to be_valid
    end

    it "rejects a request when the other student already sent one to me" do
      Friend.create!(user: recipient, friend: sender)

      expect(Friend.new(user: sender, friend: recipient)).not_to be_valid
    end

    it "rejects a status other than pending or active" do
      expect(Friend.new(user: sender, friend: recipient, status: "blocked")).not_to be_valid
    end
  end
end
