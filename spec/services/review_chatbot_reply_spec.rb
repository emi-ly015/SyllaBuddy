require "rails_helper"

RSpec.describe "ReviewChatbot#reply_to" do
  let(:user) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
  let(:course) { Course.create!(course_code: "CS-UY 4513", course_name: "Software Engineering") }
  let(:syllabus) do
    Syllabus.create!(user: user, course: course, status: "completed",
                     file: { io: File.open(Rails.root.join("features/fixtures/syllabus.pdf")), filename: "syllabus.pdf", content_type: "application/pdf" })
  end
  let!(:midterm) do
    Event.create!(user: user, course: course, syllabus: syllabus, event_name: "Midterm Exam",
                  event_type: "exam", event_time: Time.zone.parse("2026-10-15 10:00"))
  end

  def client_replying(reply, actions = [])
    double("chatbot client", respond: { reply: reply, actions: actions })
  end

  def reply_to(content, client)
    ReviewChatbot.client = client
    ReviewChatbot.new(syllabus).reply_to(content)
  end

  after { ReviewChatbot.client = nil }

  it "saves the student's message and the chatbot's reply" do
    reply_to("Looks good", client_replying("Thanks!"))

    expect(syllabus.chat_messages.map { |m| [ m.sender, m.content ] })
      .to eq([ [ "student", "Looks good" ], [ "chatbot", "Thanks!" ] ])
  end

  it "sends the chat history and the current events to the client" do
    client = client_replying("Thanks!")

    reply_to("Looks good", client)

    expect(client).to have_received(:respond).with(history: syllabus.chat_messages.first(1), events: [ midterm ])
  end

  it "confirms every event" do
    reply_to("Yes, all correct", client_replying("Confirmed.", [ { action: "confirm_all" } ]))

    expect(midterm.reload).to be_confirmed
  end

  it "moves an event to a new date and time" do
    new_time = Time.zone.parse("2026-10-20 14:00")

    reply_to("Move it", client_replying("Moved.", [ { action: "update", event_name: "Midterm Exam", event_time: new_time } ]))

    expect(midterm.reload.event_time).to eq(new_time)
  end

  it "deletes an event" do
    reply_to("Remove it", client_replying("Removed.", [ { action: "delete", event_name: "Midterm Exam" } ]))

    expect(syllabus.events).to be_empty
  end

  it "adds a missing event to the syllabus" do
    final_time = Time.zone.parse("2026-12-15 09:00")

    reply_to("Add the final", client_replying("Added.", [ { action: "add", event_name: "Final Exam", event_time: final_time, event_type: "exam" } ]))

    final = syllabus.events.find_by!(event_name: "Final Exam")
    expect([ final.event_time, final.event_type, final.user, final.course ]).to eq([ final_time, "exam", user, course ])
  end

  it "changes nothing when the chatbot asks for clarification" do
    reply_to("Move the quiz", client_replying("Which event do you mean?", [ { action: "clarify" } ]))

    expect(syllabus.events.reload).to eq([ midterm ])
    expect(midterm.reload.event_time).to eq(Time.zone.parse("2026-10-15 10:00"))
  end

  it "ignores a change for an event that does not exist" do
    reply_to("Move the quiz", client_replying("Moved.", [ { action: "update", event_name: "Quiz", event_time: Time.current } ]))

    expect(syllabus.events.reload).to eq([ midterm ])
  end
end
