require "rails_helper"

RSpec.describe User, type: :model do
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }

  def student(tier)
    User.create!(first_name: "User", last_name: tier, email: "#{tier}@nyu.edu", password: "password123", tier: tier)
  end

  def syllabus_for(user)
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end

  def send_messages(user, count, sender: "student", status: "answered")
    syllabus = syllabus_for(user)
    count.times { ChatMessage.create!(user: user, syllabus: syllabus, sender: sender, content: "Hi", status: status) }
  end

  it "gives a free student 10 chatbot messages a month" do
    expect(student("free").chatbot_messages_left).to eq(10)
  end

  it "gives a pro student 200 chatbot messages a month" do
    expect(student("pro").chatbot_messages_left).to eq(200)
  end

  it "counts only the student's answered messages" do
    user = student("free")
    send_messages(user, 2)
    send_messages(user, 1, status: "failed")
    send_messages(user, 3, sender: "chatbot")

    expect(user.chatbot_messages_left).to eq(8)
  end

  it "does not count messages from last month" do
    user = student("free")
    send_messages(user, 1)
    ChatMessage.update_all(created_at: 1.month.ago)

    expect(user.chatbot_messages_left).to eq(10)
  end

  it "cannot send more messages when none are left" do
    user = student("free")
    send_messages(user, 9)
    expect(user.can_send_chatbot_message?).to be(true)

    send_messages(user, 1)
    expect(user.can_send_chatbot_message?).to be(false)
  end
end
