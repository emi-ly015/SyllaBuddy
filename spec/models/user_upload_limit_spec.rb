require "rails_helper"

RSpec.describe User, type: :model do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  def student(tier)
    User.create!(first_name: "User", last_name: tier, email: "#{tier}@nyu.edu", password: "password123", subscription_tier: tier)
  end

  def upload_syllabi(user, count)
    count.times do
      Syllabus.create!(user: user, course: course,
                       file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
    end
  end

  it "is on the free tier by default" do
    user = User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123")

    expect(user.subscription_tier).to eq("free")
  end

  it "lets a free student upload 3 syllabi a month" do
    user = student("free")
    upload_syllabi(user, 2)
    expect(user.can_upload_syllabus?).to be(true)

    upload_syllabi(user, 1)
    expect(user.can_upload_syllabus?).to be(false)
  end

  it "lets a pro student upload 15 syllabi a month" do
    user = student("pro")
    upload_syllabi(user, 14)
    expect(user.can_upload_syllabus?).to be(true)

    upload_syllabi(user, 1)
    expect(user.can_upload_syllabus?).to be(false)
  end

  it "resets the upload limit on the first day of next month" do
    expect(student("free").upload_limit_resets_on).to eq(Date.current.next_month.beginning_of_month)
  end
end
