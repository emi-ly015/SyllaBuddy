# Feature: Syllabus Upload & Event Extraction

## User Story 1: Upload Syllabus

As a student, I want to upload my course syllabus as a PDF so that the app can automatically process it and extract important course dates.

### Acceptance Criteria

1. When the student uploads a valid PDF, the system accepts the file and starts the extraction process.
2. If the uploaded file is not a PDF, or is an empty or corrupted PDF, the system displays an error message, and the student stays on the upload page and can select a new file.
3. If the uploaded file is larger than 10 MB, the system rejects the file and displays an error message.
4. When a Free student reaches the monthly upload limit (currently 3 per month), the system blocks the upload and displays a message suggesting an upgrade to Pro.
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
2. Each extracted event includes its title, date(with specific time), and event type.
3. An extracted event with missing fields is shown with a "Needs review" label.
4. If the PDF is not a syllabus or no relevant events are found, the system displays a "No events found" message.
5. The extracted events are displayed as unconfirmed until the student reviews them.

## Out of Scope

1. Confirming, editing, adding, or deleting extracted events is handled by the AI Syllabus Review Chatbot feature.
2. Syncing confirmed events to Google Calendar is handled by the Google Calendar Sync feature.
