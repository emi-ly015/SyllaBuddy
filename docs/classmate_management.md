# Feature: Classmate Management

## User Story 1: Send a friend request

**As a** student
**I want to** send a friend request to another student
**So that** I can connect with classmates and see their timetables

**Acceptance criteria**

- From a classmate's profile or the classmate list, I can click "Add Friend".
- After sending, a pending request is recorded and I see a confirmation
  (e.g., "Friend request sent to Jordan Lee.").
- I cannot send a request to myself, I see an error message.
- If a request is already pending between us (sent by me or by them), no
  duplicate is created and I see "Request already pending."
- If we are already friends, the "Add Friend" button is not shown.

## User Story 2: Respond to incoming friend requests

**As a** student
**I want to** accept or decline friend requests I've received
**So that** I control who can see my timetable

**Acceptance criteria**

- I can see a list of pending requests addressed to me.
- Accepting a request makes us friends, removes it from my pending list, and
  shows each of us in the other's friends list.
- Declining a request removes it, and we do not become friends.
- I cannot accept or decline a request that was sent to someone else.
- If the sender cancels the request before I respond, I see
  "This request is no longer available."

## User Story 3: View a friend's timetable

**As a** student
**I want to** view my friends' timetables
**So that** I can find times when we are both free

**Acceptance criteria**

- From my friends list, I can open an active friend's timetable.
- If I am not friends with a student (or the request is only pending), I am
  denied access and shown an error message.
- If a friend has no events, I see an empty timetable with a
  "No events this week" message rather than an error.
- If a friend removes me, I immediately lose access to their timetable.

## User Story 4: Remove a friend

**As a** student
**I want to** remove someone from my friends list
**So that** I can stop sharing my timetable with them

**Acceptance criteria**

- I can remove a friend after confirming, and they disappear from my friends
  list (and I from theirs).
- After removal, neither of us can view the other's timetable.
- I cannot remove a student who is not my friend.
- After removal, either of us can send a new friend request.

## Out of scope (future work)

- Blocking or reporting users, and friend suggestions.
- Email/SMS/push notifications for friend requests.
- Classmate search and profile-visit history (covered by Peer Connection).
- Rendering and editing of timetable events (covered by Interactive Timetable
  & Meeting Scheduling; this feature only controls who is allowed to see it).


## MVC Outline

### Model(s)

- A `Friend` model with `user_id:integer` (the student who sent the request),
  `friend_id:integer` (the student who received it), and `status:string`
  (`pending` or `active`, defaulting to `pending`). It rejects requests to
  yourself and duplicate requests between the same two students.
- The existing `User` model gets a `friends` association (students I have an
  `active` friendship with) and a `friends_with?(other_user)` method.

### View(s)

- A `friends/index.html.erb` page showing my friends (each with a "View
  Timetable" link and a "Remove" button), my incoming requests (with "Accept"
  and "Decline" buttons), and the requests I have sent.
- An "Add Friend" button on the existing `users/show.html.erb` profile page and
  classmate list, which changes to "Request Pending" or disappears depending on
  our relationship.
- The timetable page (built in the Timetable feature) shows a "No events this
  week" message when empty, and an access-denied message for non-friends.

### Controller(s)

- A `FriendsController` with:
  - `index` to list friends and requests,
  - `create` to send a friend request,
  - `update` to accept a request,
  - `destroy` to decline a request, cancel one I sent, or remove a friend.
- The timetable controller's `show` action (from the Timetable feature) checks
  that the viewer is the owner or an active friend before showing the page.