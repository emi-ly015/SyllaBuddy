# Feature: AI Syllabus Review Chatbot

## User Story 1: Review Extracted Events with the Chatbot

As a student, I want the chatbot to walk me through the events extracted from my syllabus so that I can check whether they were extracted correctly.

### Acceptance Criteria

1. After extraction finishes, the student can open a review chat for that syllabus.
2. The chatbot lists the extracted events and asks the student whether they are correct.
3. When the student confirms that the events are correct, the events are marked as confirmed.
4. If the syllabus has no extracted events, the chatbot tells the student that there is nothing to review.
5. The student cannot open a review chat for another student's syllabus.

## User Story 2: Fix Incorrect Events Through the Chat

As a student, I want to tell the chatbot which events are wrong so that I can fix them without editing each event by hand.

### Acceptance Criteria

1. When the student asks to change an event's date or time, the chatbot updates that event and shows the updated details.
2. When the student asks to delete an event, the chatbot removes it from the list of extracted events.
3. When the student asks to add a missing event, the chatbot adds it to the list of extracted events.
4. If the student's request does not match any event, the chatbot asks the student to clarify which event they mean.
5. If the student sends an empty message, the system does not send it to the chatbot, displays an error message, and does not count it toward the monthly message limit.

## User Story 3: Message Limits and Chat History

As a student, I want my review chat to be saved and to know how many messages I have left so that I can continue reviewing later without losing my progress.

### Acceptance Criteria

1. The chat history is saved and displayed when the student opens the same review chat again.
2. The system displays how many chatbot messages the student has left this month.
3. Each student can send messages up to the monthly limit of their tier (currently 10 for Free and 200 for Pro).
4. When a student reaches the monthly limit, the system blocks new messages. A Free student sees a message suggesting an upgrade to Pro, and a Pro student sees the date when the limit resets.
5. If the chatbot fails to respond, the system displays an error message, the student's message is not counted toward the limit, and the student can try again.

## Out of Scope

1. Uploading a syllabus and extracting its events is handled by the Syllabus Upload & Event Extraction feature.
2. Syncing confirmed events to Google Calendar is handled by the Google Calendar Sync feature.
