require "rails_helper"

RSpec.describe "Events", type: :request do
    let(:alice) { User.create!(first_name: "User", last_name: "1", email: "user1@nyu.edu", password: "password123") }
    let(:bob)   { User.create!(first_name: "User", last_name: "2", email: "user2@nyu.edu", password: "password123") }
    let(:start_at) { Time.zone.local(2026, 12, 1, 10) }
    let(:valid_params) do
        { event: { event_name: "Study Group", start_time: "2026-12-01 10:00", end_time: "2026-12-01 11:00" } }
    end

    def create_event(owner, name = "Study Group")
        Event.create!(user: owner, event_name: name, event_type: "personal",
                      start_time: start_at, end_time: start_at + 1.hour)
    end

    context "when signed in" do
        before { sign_in alice }

        describe "GET /events/new" do
            it "renders the form" do
                get new_event_path

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Event name", "Start time", "End time", "Save Event")
            end
        end

        describe "POST /events" do
            it "creates an event owned by me and shows it on that week's timetable" do
                expect { post events_path, params: valid_params }.to change(alice.events, :count).by(1)

                expect(response).to redirect_to(user_timetable_path(alice, date: "2026-12-01"))
                expect(flash[:notice]).to eq("Event was successfully added.")
            end

            it "ignores a user_id sent in the params" do
                post events_path, params: { event: valid_params[:event].merge(user_id: bob.id) }

                expect(Event.last.user).to eq(alice)
            end

            it "rejects a blank name" do
                expect {
                    post events_path, params: { event: valid_params[:event].merge(event_name: "") }
                }.not_to change(Event, :count)

                expect(response).to have_http_status(422)
                expect(response.body).to include("Event name can&#39;t be blank.")
            end

            it "rejects an end time before the start time" do
                expect {
                    post events_path, params: { event: valid_params[:event].merge(end_time: "2026-12-01 09:00") }
                }.not_to change(Event, :count)

                expect(response.body).to include("End time must be after start time.")
            end
        end

        describe "GET /events/:id/edit" do
            it "renders the form for my own event" do
                get edit_event_path(create_event(alice))

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Update Event")
            end

            it "denies access to another student's event" do
                get edit_event_path(create_event(bob, "Private Meeting"))

                expect(response).to redirect_to(user_timetable_path(alice))
                expect(flash[:alert]).to eq("You are not allowed to change this event.")
            end
        end

        describe "PATCH /events/:id" do
            it "updates my event" do
                event = create_event(alice)

                patch event_path(event), params: { event: { event_name: "Review Session" } }

                expect(event.reload.event_name).to eq("Review Session")
                expect(response).to redirect_to(user_timetable_path(alice, date: "2026-12-01"))
                expect(flash[:notice]).to eq("Event was successfully updated.")
            end

            it "rejects a blank name and keeps the old one" do
                event = create_event(alice)

                patch event_path(event), params: { event: { event_name: "" } }

                expect(response).to have_http_status(422)
                expect(event.reload.event_name).to eq("Study Group")
            end

            it "refuses to update another student's event" do
                event = create_event(bob, "Private Meeting")

                patch event_path(event), params: { event: { event_name: "Hacked" } }

                expect(event.reload.event_name).to eq("Private Meeting")
                expect(flash[:alert]).to eq("You are not allowed to change this event.")
            end
        end

        describe "GET /events/:id" do
            it "shows my event with an Invite Friend link" do
                get event_path(create_event(alice))

                expect(response).to have_http_status(:ok)
                expect(response.body).to include("Study Group", "Invite Friend")
            end

            it "denies access to another student's event" do
                get event_path(create_event(bob, "Private Meeting"))

                expect(response).to redirect_to(user_timetable_path(alice))
            end
        end

        describe "DELETE /events/:id" do
            it "deletes my event" do
                event = create_event(alice)

                expect { delete event_path(event) }.to change(Event, :count).by(-1)

                expect(response).to redirect_to(user_timetable_path(alice))
                expect(flash[:notice]).to eq("Event was successfully deleted.")
            end

            it "refuses to delete another student's event" do
                event = create_event(bob, "Private Meeting")

                expect { delete event_path(event) }.not_to change(Event, :count)

                expect(response).to redirect_to(user_timetable_path(alice))
                expect(flash[:alert]).to eq("You are not allowed to change this event.")
            end

            it "removes pending invitations together with the event" do
                Friend.create!(user: alice, friend: bob, status: "active")
                event = create_event(alice)
                MeetingInvitation.create!(event: event, sender: alice, recipient: bob)

                expect { delete event_path(event) }.to change(MeetingInvitation, :count).by(-1)
            end
        end

        describe "location" do
            it "saves the optional location" do
                post events_path, params: { event: valid_params[:event].merge(location: "Room 301") }

                expect(Event.last.location).to eq("Room 301")
            end

            it "saves an event without a location" do
                post events_path, params: valid_params

                expect(Event.last.location).to be_blank
            end

            it "offers a Location field on the form and shows it on the event page" do
                get new_event_path
                expect(response.body).to include("Location")

                event = create_event(alice)
                event.update!(location: "Room 301")
                get event_path(event)
                expect(response.body).to include("Room 301")
            end
        end

        describe "overlap notices" do
            let(:overlapping) { { event: { event_name: "Lab", start_time: "2026-12-01 10:30", end_time: "2026-12-01 11:30" } } }

            it "still creates an overlapping event and mentions the overlap" do
                create_event(alice)

                expect { post events_path, params: overlapping }.to change(alice.events, :count).by(1)

                expect(flash[:notice]).to include("Event was successfully added.")
                expect(flash[:notice]).to include("This event overlaps with Study Group.")
            end

            it "mentions the overlap when an edit creates one" do
                create_event(alice)
                later = Event.create!(user: alice, event_name: "Lab", start_time: start_at + 3.hours,
                                      end_time: start_at + 4.hours)

                patch event_path(later), params: { event: { start_time: "2026-12-01 10:30", end_time: "2026-12-01 11:30" } }

                expect(flash[:notice]).to include("This event overlaps with Study Group.")
            end

            it "adds no notice when nothing overlaps" do
                post events_path, params: valid_params

                expect(flash[:notice]).to eq("Event was successfully added.")
            end
        end
    end

    context "when signed out" do
        it "redirects to sign in" do
            get new_event_path

            expect(response).to redirect_to(new_user_session_path)
        end
    end
end
