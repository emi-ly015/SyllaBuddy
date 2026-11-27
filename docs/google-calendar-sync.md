## Feature: Google Calendar Sync

# User Story 1
As a signed-in user, I want confirmed events extracted from my uploaded syllabi to be synced to Google Calendar so that I can synchronize my academic schedule between both platforms.

# Acceptance Criteria
1. Happy path: A user clicks 'Sync with Google Calendar' on an event extracted from an uploaded syllabus that has already been confirmed. The event is successfully added to their connected Google Calendar with the correct details.
2. Sad path: A user attempts to sync a confirmed event to Google Calendar without having connected their Google Calendar account. The application does not sync the event and prompts the user to connect their account first.
3. Edge Case: A user attempts to sync an event that has already been synchronized with Google Calendar. The application recognizes the existing synchronized event and does not create a duplicate.

# User Story 2
As a signed-in user, I want changes made to my events in Google Calendar to be reflected in SyllaBuddy so that my events display consistent information across both platforms.

# Acceptance Criteria
1. Happy path: A user changes the time of a synchronized event in Google Calendar and saves the changes. The updated event time is reflected on the SyllaBuddy timetable.
2. Sad path: A user edits a synchronized event in Google Calendar but does not save the changes. The event remains unchanged in Google Calendar, and SyllaBuddy continues displaying the original event information.
3. Edge case: A user edits a synchronized event in Google Calendar without changing any event details. The event in SyllaBuddy remains unchanged and no duplicate event is created.

# User Story 3
As a signed-in user, I want to connect my Google Calendar account to SyllaBuddy so that I can securely authorize synchronization of my academic events between both platforms.

# Acceptance Criteria
1. Happy path: A user selects "Connect Google Calendar" and grants SyllaBuddy the required Google Calendar permissions. Their account is successfully connected and confirmed events can be synchronized with Google Calendar.
2. Sad path: A user attempts to connect their Google Calendar account but denies the requested permissions. SyllaBuddy does not establish the connection and no events are synchronized to Google Calendar.
3. Edge case: A user attempts to connect a Google Calendar account that is already connected to SyllaBuddy. The application recognizes the existing connection and does not create a duplicate connection.

## MVC Components

# Models
1.  Event (existing)
    *  New attributes: google_calendar_event_id:string - stores the ID of the corresponding event in Google Calendar
    * Only confirmed events can be synchronized with Google Calendar
    * Events with an existing Google Calendar event ID should not create duplicate events
2. GoogleCalendarConnection (new model)
    * user_id:integer — identifies the student who connected their Google Calendar
    * google_account_email:string — identifies the connected Google account
    * access_token:text and refresh_token:text — securely encrypted credentials used to access Google Calendar
    * token_expires_at:datetime — records when the access token expires
    * sync_token:string — tracks changes received from Google Calendar.
    * belongs_to: user
    * A student can have only one active Google Calendar connection to prevent duplicate connections
3. User (existing)
    * has_one :google_calendar_connection.
    * A user must have an authorized Google Calendar connection before synchronizing events

# Views
1. google_calendar_connections/new.html.erb: A page displaying a "Connect Google Calendar" button that allows users to authorize access to Google Calendar account. An error message is displayed if authorization fails.
2. google_calendar_connections/show.html.erb: A page showing the student's Google Calendar connection status and connected account. If the account is already connected, the user sees a confirmation instead of creating another connection

# Controllers
1. GoogleCalendarConnectionsController (new)
    * before_action :authenticate_user! to require students to sign in
    * new - displays the Google Calendar connection page
    * create - initiates the Google authorization process
    * show - displays the student's current Google Calendar connection status
    * callback - processes Google's authorization response and saves the connection credentials if permission granted
    * If authorization is denied, the application displays an error message without creating a connection
2. CalendarSyncsController (new)
    * before_action :authenticate_user! to require students to sign in
    * create - synchronizes a confirmed SyllaBuddy event to the student's connected Google Calendar. If no connection exists, the student is prompted to connect their Google Calendar first.
    * Checks whether the event has already been synchronized to prevent duplicate events

## Other Components
1. GoogleCalendarService (service in app/services)
    * Communicates with the Google Calendar API to create events and retrieve changes to previously synchronized events
2. SyncGoogleCalendarChangesJob
    * Retrieves saved changes to synchronized Google Calendar events and updates the corresponding SyllaBuddy event records
    * Leaves events unchanged when no updated information is received

## Out of Scope
* Uploading syllabi and extracting academic events is handled by the Syllabus Upload & Event Extraction feature.
* Editing and displaying the student's timetable interface is handled by the Interactive Timetable feature. Google Calendar Sync is responsible for updating the underlying synchronized event data.