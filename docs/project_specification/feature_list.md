# 4.0 Comprehensive Feature List 
**File: [`docs/project_specification/feature_list.md`]**

|Feature Name|Target User Role|Description|Tier Availability|
|---|---|---|---|
|User Registration|Student|Create a new account after filling out required fields including ones necessary for verification. Data synced to a user profile includes settings, chat history, post and comment history, and timetable schedule.|Free, Pro|
|User Profile Management|Student|Set up a personal profile to display name, profile picture, school year, major, and shared friends.|Free, Pro|
|Peer Connection|Student|Find and connect with peers who took the same or past classes, view visitor history on a user’s own profile, initiate networking.|Free, Pro|
|Peer Feed & Chat|Student|Share experiences and resources or ask questions in a post that the user’s friends can see, see posts from friends on their feed, privately message a user directly, report content violations.|Free (limited AI suggested messages), Pro|
|Content Moderation|Moderator|Flag, review, and/or remove posts, comments, and messages that are content violations, hit users with warnings, ban repeat offenders.|N/A|
|Classmate Management|Student|Send or accept friend requests which allows users to view another user’s timetable.|Free, Pro|
|Interactive Timetable & Meeting Scheduling|Student|Add, update, and delete events in the timetable which includes details like time and/or location, send meeting invitations to friends which are added to their timetables if accepted.|Free, Pro|
|Course Catalog & Filtering|Student|Add, update, delete, and organize courses for a user’s current semester, with filters for subject and current/previous semesters.|Free, Pro|
|Notifications|Student|Notify students about upcoming events such as deadlines, meetings, classings, generating and sending a summarized version of the events in the upcoming week’s schedule.|Free, Pro|
|Syllabus Upload & Event Extraction|Student|Upload a course syllabus PDF. A background job sends it to Gemini, which extracts exam dates, deadlines, and recitation times and saves them as events for the student to review and confirm.|Free (limited), Pro|
|AI Syllabus Review Chatbot|Student|After extraction, the chatbot asks the student whether the key events were extracted correctly and helps them review and fix them. Chat history is saved.|Free (10 messages per month), Pro (200 messages per month)|
|Google Calendar Sync|Student|Sync confirmed events to the student's Google Calendar. Changes made in Google Calendar are also reflected on our platform.|Free, Pro|
|AI Academic & Career Assistant|Student|Recommends projects that a student can add to their resume based on their skills and previous projects, builds concept mind maps based on the courses a user has taken, drafts cold emails for networking. |Free (limited chats with AI per time period), Pro|
|System-Wide Security & Audit Logging|Admin|Real-time tracking and immutable audit trails of sensitive actions, including role reassignments, grade modifications, SSO events, and external API token usage.|Free, Pro|
