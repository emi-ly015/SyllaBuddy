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

## MVC Components

### Models

1. **ChatMessage** (existing: `user_id`, `sender`, `content`)
   - New attributes: `syllabus_id` (foreign key, so each review chat belongs to one syllabus) and `status:string` (`answered` or `failed`, only used for the student's messages).
   - `sender` is either `student` or `chatbot`.
   - Validation: `content` cannot be blank.
2. **Syllabus** (from the Syllabus Upload feature)
   - `has_many :chat_messages`.
   - The review chat is only available when the syllabus status is `completed`.
3. **Event** (from the Syllabus Upload feature: `event_name`, `event_time`, `event_type`, `syllabus_id`, `confirmed`)
   - The chatbot changes, deletes, adds, and confirms the events of the syllabus being reviewed.
4. **User**
   - Uses `subscription_tier` (from the Syllabus Upload feature).
   - `monthly_chat_limit` method that returns 10 for Free and 200 for Pro.
   - `chat_messages_left` method that counts the student's `answered` messages this month and subtracts them from the limit. Messages that failed or were never sent are not counted.

### Views

1. `chat_messages/index.html.erb`: the review chat page for one syllabus. It shows the chat history, the current list of events (reusing the `syllabi/_events.html.erb` partial), a message box with a "Send" button, and "X messages left this month".
   - When the limit is reached, the message box is disabled. A Free student sees an upgrade message, and a Pro student sees the reset date.
   - Error messages for empty messages and chatbot failures are shown above the message box.
2. `chat_messages/_chat_message.html.erb`: a partial for one chat bubble, styled differently for the student and the chatbot.
3. `chat_messages/create.turbo_stream.erb`: adds the new messages and the updated event list to the page without a full reload (Hotwire).

### Controllers

1. **ChatMessagesController** (existing), nested under syllabi: `GET /syllabi/:syllabus_id/chat_messages` and `POST /syllabi/:syllabus_id/chat_messages`.
   - `before_action :authenticate_user!` (Devise).
   - Finds the syllabus through `current_user.syllabi`, so a student who opens another student's syllabus is redirected with an error message.
   - `index`: shows the chat. On the first visit, it creates the chatbot's opening message, which lists the events and asks whether they are correct, or says there is nothing to review when there are no events.
   - `create`: rejects a blank message before calling the API, checks the monthly limit, sends the message to the chatbot, saves the reply, and marks the student's message as `answered` or `failed`.

### Other Components

1. **ReviewChatbot** (service in `app/services`): sends the chat history and the current events to the Gemini API and gets back a reply and a list of actions (`update`, `delete`, `add`, `confirm_all`, or `clarify`). It applies the actions to the syllabus's events in a transaction. Like `GeminiSyllabusExtractor`, its client can be swapped for a fake in the Cucumber tests.

## Out of Scope

1. Uploading a syllabus and extracting its events is handled by the Syllabus Upload & Event Extraction feature.
2. Syncing confirmed events to Google Calendar is handled by the Google Calendar Sync feature.
