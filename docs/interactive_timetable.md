# Interactive Timetable & Meeting Scheduling

## User Story 1: Add an event to my timetable

**As a** student
**I want to** add an event with a time and location to my timetable
**So that** I can see everything I have to do in one weekly view

**Acceptance criteria**

- From my timetable, I can click "Add Event", enter a name, start time, end time,
  and an optional location, and save it. The event appears on the correct day and
  time, and I see "Event was successfully added."
- If I leave the event name blank, the event is not saved and I see
  "Event name can't be blank."
- If the end time is not after the start time, the event is not saved and I see
  "End time must be after start time."
- I can save an event without a location.
- If a new event overlaps with an existing one, both events are kept and I see
  a notice that they overlap.

## User Story 2: Update or delete an event

**As a** student
**I want to** change or remove events on my timetable
**So that** my schedule stays accurate when plans change

**Acceptance criteria**

- I can edit an event's name, time, or location, and the timetable shows the
  updated details with "Event was successfully updated."
- If I save an edit with invalid information (such as a blank name), I see an
  error and the event keeps its previous details.
- I can delete an event after confirming, and it disappears from my timetable.
- I cannot edit or delete another student's event; I see an access-denied
  message.
- If I delete an event that friends already accepted, their copies stay on their
  timetables.

## User Story 3: Invite a friend to a meeting

**As a** student
**I want to** invite a friend to one of my events
**So that** we can meet at a time that works for both of us

**Acceptance criteria**

- From an event, I can click "Invite Friend", choose a friend, and send the
  invitation. I see "Meeting invitation sent to Jordan Lee."
- Only my friends can be chosen. If I try to invite someone who is not my friend,
  the invitation is not sent and I see an error message.
- If I have already invited the same friend to the same event, no duplicate is
  sent and I see "Invitation already sent."
- If I have no friends yet, the invite option tells me to add friends first.

## User Story 4: Respond to a meeting invitation

**As a** student
**I want to** accept or decline meeting invitations from friends
**So that** I only add meetings I plan to attend to my timetable

**Acceptance criteria**

- I can see a list of pending invitations with each meeting's name, time, location,
  and who invited me.
- Accepting an invitation adds the meeting to my timetable, removes it from my
  pending list, and the sender can see that I accepted.
- Declining an invitation removes it from my pending list and does not add the
  meeting to my timetable.
- If an accepted meeting overlaps with an event I already have, it is still added
  and I see a notice that they overlap.
- If the sender deleted the event before I respond, I see
  "This invitation is no longer available."

## Out of scope (future work)

- Recurring events (for example, weekly classes).
- Reminders and notifications for upcoming events (covered by Notifications).
- Inviting several friends at once and suggesting times when everyone is free.
- Deciding who may view someone's timetable (covered by Classmate Management).



## MVC Outline

### Model(s)

- An `Event` model with `user_id:integer`, `event_name:string`,
  `event_type:string`, `start_time:datetime`, `end_time:datetime`, and
  `location:string` (optional). It requires a name and an end time after the
  start time.
- A new `MeetingInvitation` model with `event_id:integer` (the sender's event),
  `sender_id:integer`, `recipient_id:integer`, and `status:string` (`pending`,
  `accepted`, or `declined`, defaulting to `pending`). It only allows
  invitations between friends and rejects duplicates for the same event and
  friend. Accepting an invitation adds a copy of the event to the recipient's
  timetable.
- The existing `User` model gets an `events` association and associations for
  the invitations a student has sent and received.

### View(s)

- A `timetables/show.html.erb` page showing a student's weekly timetable, with an
  "Add Event" button and each event's name, time, and location. It also shows a
  "No events this week" message when empty. Classmate Management reuses this
  page for a friend's timetable.
- An `events/new.html.erb` view with a form for adding an event, and an
  `events/edit.html.erb` view with the same form for updating one.
- An `events/show.html.erb` page with the event details, "Edit," "Delete," and
  "Invite Friend" buttons.
- A `meeting_invitations/new.html.erb` view with a list of friends to choose from
  and a "Send Invitation" button.
- A `meeting_invitations/index.html.erb` view listing pending invitations, each
  with "Accept" and "Decline" buttons.

### Controller(s)

- A `TimetablesController` with `show` to display a student's weekly timetable.
- An `EventsController` with:
  - `show` to display one event,
  - `new` and `create` to add an event,
  - `edit` and `update` to change an event,
  - `destroy` to delete an event.
- A `MeetingInvitationsController` with:
  - `index` to list my pending invitations,
  - `new` and `create` to send an invitation,
  - `update` to accept or decline an invitation.