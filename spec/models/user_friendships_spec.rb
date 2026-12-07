require "rails_helper"

RSpec.describe User, "friendships", type: :model do
  let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
  let(:carol) { User.create!(first_name: "User", last_name: "3", email: "user3@nyu.edu", password: "password123") }

  describe "#friends" do
    it "includes students with an active friendship in either direction" do
      Friend.create!(user: alice, friend: bob, status: "active")
      Friend.create!(user: carol, friend: alice, status: "active")

      expect(alice.friends).to contain_exactly(bob, carol)
    end

    it "excludes students with only a pending request" do
      Friend.create!(user: alice, friend: bob, status: "pending")

      expect(alice.friends).to be_empty
    end
  end

  describe "#full_name" do
    it "joins first and last name" do
      expect(alice.full_name).to eq("User 1")
    end
  end

  describe "#friends_with?" do
    it "is true for an active friend" do
      Friend.create!(user: alice, friend: bob, status: "active")

      expect(alice.friends_with?(bob)).to be true
      expect(bob.friends_with?(alice)).to be true
    end

    it "is false for a stranger or a pending request" do
      Friend.create!(user: alice, friend: bob, status: "pending")

      expect(alice.friends_with?(bob)).to be false
      expect(alice.friends_with?(carol)).to be false
    end
  end
end
