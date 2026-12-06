require "rails_helper"

RSpec.describe "Timetables", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:this_week) { Time.current.beginning_of_week + 1.day + 10.hours }

    describe "GET /users/:user_id/timetable" do
        context "when signed in" do
            before { sign_in alice }

            it "shows an active friend's events for this week" do
                Friend.create!(user: alice, friend: bob, status: "active")
                Event.create!(user: bob, event_name: "CS Midterm", event_type: "personal", event_time: this_week)

                get user_timetable_path(bob)

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("CS Midterm")
            end

            it "shows a message when the friend has no events" do
                Friend.create!(user: alice, friend: bob, status: "active")

                get user_timetable_path(bob)

                expect(response.body).to include("No events this week")
            end

            it "leaves out events from other weeks" do
                Friend.create!(user: alice, friend: bob, status: "active")
                Event.create!(user: bob, event_name: "Old Quiz", event_type: "personal",
                              event_time: Time.current.beginning_of_week - 2.days)

                get user_timetable_path(bob)

                expect(response.body).not_to include("Old Quiz")
                expect(response.body).to include("No events this week")
            end

            it "lets me view my own timetable" do
                Event.create!(user: alice, event_name: "My Lab", event_type: "personal", event_time: this_week)

                get user_timetable_path(alice)

                expect(response.body).to include("My Lab")
            end

            it "denies a stranger" do
                Event.create!(user: bob, event_name: "Secret", event_type: "personal", event_time: this_week)

                get user_timetable_path(bob)

                expect(response).to redirect_to(friends_path)
                expect(flash[:alert]).to eq("You must be friends to view this timetable.")
            end

            it "denies a student whose request is only pending" do
                Friend.create!(user: alice, friend: bob)

                get user_timetable_path(bob)

                expect(flash[:alert]).to eq("You must be friends to view this timetable.")
            end

            it "shows the week of the date param" do
                Event.create!(user: alice, event_name: "Old Quiz", event_type: "personal",
                              event_time: this_week - 3.weeks)

                get user_timetable_path(alice, date: (this_week - 3.weeks).to_date.to_s)

                expect(response.body).to include("Old Quiz")
            end

            it "falls back to the current week for an invalid date" do
                get user_timetable_path(alice, date: "not-a-date")

                expect(response).to have_http_status(:ok)
            end

            it "offers Add Event on my own timetable only" do
                Friend.create!(user: alice, friend: bob, status: "active")

                get user_timetable_path(alice)
                expect(response.body).to include("Add Event")

                get user_timetable_path(bob)
                expect(response.body).not_to include("Add Event")
            end

            it "shows an event I accepted an invitation to" do
                Friend.create!(user: alice, friend: bob, status: "active")
                event = Event.create!(user: bob, event_name: "Group Project", event_type: "personal", event_time: this_week)
                MeetingInvitation.create!(event: event, sender: bob, recipient: alice, status: "accepted")

                get user_timetable_path(alice)

                expect(response.body).to include("Group Project")
            end

            it "does not show an event I declined" do
                Friend.create!(user: alice, friend: bob, status: "active")
                event = Event.create!(user: bob, event_name: "Group Project", event_type: "personal", event_time: this_week)
                MeetingInvitation.create!(event: event, sender: bob, recipient: alice, status: "declined")

                get user_timetable_path(alice)

                expect(response.body).not_to include("Group Project")
            end

            it "keeps an accepted meeting after the sender deletes the original" do
                Friend.create!(user: alice, friend: bob, status: "active")
                event = Event.create!(user: bob, event_name: "Group Project", event_type: "personal", event_time: this_week)
                MeetingInvitation.create!(event: event, sender: bob, recipient: alice).respond("accepted")

                event.destroy
                get user_timetable_path(alice)

                expect(response.body).to include("Group Project")
            end
        end

        context "when signed out" do
            it "redirects to sign in" do
                get user_timetable_path(bob)

                expect(response).to redirect_to(new_user_session_path)
            end
        end
    end
end
