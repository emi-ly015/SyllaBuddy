# Feature: Syllabus Upload & Event Extraction

## User Story 1: Upload Syllabus

As a student, I want to upload my course syllabus as a PDF so that the app can automatically process it and extract important course dates.

### Acceptance Criteria

1. When the student uploads a valid PDF, the system accepts the file and starts the extraction process.
2. If the uploaded file is not a PDF, or is an empty or corrupted PDF, the system displays an error message, and the student stays on the upload page and can select a new file.
3. If the uploaded file is larger than 10 MB, the system rejects the file and displays an error message.
4. Each student can upload syllabi up to the monthly limit of their tier (currently 3 for Free and 15 for Pro). When a student reaches the limit, the system blocks the upload. A Free student sees a message suggesting an upgrade to Pro, and a Pro student sees the date when the limit resets.
5. If a user who is not signed in visits the upload page, the system redirects them to the sign-in page.

## User Story 2: View Extraction Status

As a student, I want to see the extraction status of my uploaded syllabus so that I know when the results are ready.

### Acceptance Criteria

1. The system displays a "Processing" status while the syllabus is being processed.
2. The system displays a "Completed" status when extraction finishes successfully.
3. If extraction fails, the system displays a "Failed" status and an error message.
4. The student can retry a failed extraction.
5. The Retry button is hidden while the status is "Processing", so the same syllabus cannot be processed twice at the same time.

## User Story 3: View Extracted Events

As a student, I want to view the events extracted from my syllabus so that I can review the important course dates.

### Acceptance Criteria

1. The system displays the extracted exam dates, deadlines, and recitation times.
2. Each extracted event includes its title, date (with specific time), and event type.
3. An extracted event with missing fields is shown with a "Needs review" label.
4. If the PDF is not a syllabus or no relevant events are found, the system displays a "No events found" message.
5. The extracted events are displayed as unconfirmed until the student reviews them.

## MVC Components

### Models

1. **Syllabus** (existing: `user_id`, `course_id`, `has_one_attached :file`)
   - New attributes: `status:string` (`processing`, `completed`, `failed`) and `error_message:text`.
   - Validations: a file must be attached, it must be a PDF (content type and `%PDF` header), it must not be empty, and it must be 10 MB or smaller.
   - Validation: a student cannot create more syllabi in the current month than their tier allows (3 for Free, 15 for Pro).
   - `has_many :events`.
2. **Event** (existing: `event_name`, `event_type`, `event_time`, `location`)
   - New attributes: `user_id`, `course_id`, and `syllabus_id` (foreign keys), and `confirmed:boolean` (default `false`).
   - `event_type` is one of `exam`, `deadline`, or `recitation`.
   - `needs_review?` method that returns true when `event_name`, `event_time`, or `event_type` is missing.
3. **User**
   - New attribute: `subscription_tier:string` (`free` or `pro`), used for the monthly upload limit.
   - `has_many :syllabi` and `has_many :events`.

### Views

1. `syllabi/new.html.erb`: an upload form with a course dropdown, a PDF file field, and an "Upload Syllabus" button. Validation errors and the upgrade message for the Free tier limit are shown on this page.
2. `syllabi/show.html.erb`: the status of the syllabus ("Processing", "Completed", or "Failed") with an error message and a "Retry" button only when the status is "Failed".
3. `syllabi/_events.html.erb`: a partial on the show page that lists the extracted events with their title, date and time, and type. Each event shows an "Unconfirmed" label, and events with missing fields show a "Needs review" label. If there are no events, it shows "No events found".
4. `syllabi/index.html.erb`: a list of the student's uploaded syllabi and their status.

### Controllers

1. **SyllabiController** (existing)
   - `before_action :authenticate_user!` (Devise) that redirects users who are not signed in to the sign-in page.
   - `index`, `new`, `create`, and `show` actions. `create` saves the syllabus with status `processing` and starts the extraction job.
   - A new `retry` member action (`POST /syllabi/:id/retry`) that is only allowed when the status is `failed`.
   - A student can only view their own syllabi.

### Other Components

1. **ExtractSyllabusEventsJob** (Solid Queue background job): sends the PDF to the Gemini API, saves the returned events as unconfirmed `Event` records, and sets the syllabus status to `completed` or `failed`.
2. **GeminiSyllabusExtractor** (service in `app/services`): builds the Gemini request and parses the structured JSON response into event attributes. Its API client can be swapped through `GeminiSyllabusExtractor.client`, so the Cucumber tests use a fake client (`features/support/fake_gemini_client.rb`) and never call the real API.

## Out of Scope

1. Confirming, editing, adding, or deleting extracted events is handled by the AI Syllabus Review Chatbot feature.
2. Syncing confirmed events to Google Calendar is handled by the Google Calendar Sync feature.
