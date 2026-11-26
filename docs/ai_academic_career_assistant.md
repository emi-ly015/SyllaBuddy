# Feature: AI Academic & Career Assistant

## User Story 1: Get Resume Project Recommendations

As a student, I want to get project recommendations based on my resume so that I can build projects that show skills my resume does not have yet.

### Acceptance Criteria

1. When the student uploads their resume as a PDF, the assistant displays a list of recommended projects, each with a title, a short description, and the skills it would add.
2. The recommended projects focus on skills that are not already shown on the student's resume.
3. The student can save a recommended project, and it appears in a private "Saved Projects" list on the assistant page.
4. If the student submits without uploading a resume or entering any skills, or uploads a file that is not a PDF, the system displays an error message.
5. If the student does not have a resume yet, they can enter their skills instead, and the assistant still displays recommendations based on the skills.
6. The assistant is only available to Pro students. A Free student who opens the assistant page sees a message suggesting an upgrade to Pro.

## User Story 2: Build a Course Mind Map

As a student, I want the assistant to build a concept mind map from the courses I have taken so that I can see how the topics I have learned connect to each other.

### Acceptance Criteria

1. The assistant builds a mind map from the courses in the student's course list, using each course's uploaded syllabus to find its main concepts.
2. The mind map shows each course and its main concepts, with links between related concepts.
3. If the student has no courses, the system displays a message asking the student to add courses first.
4. If a course has no uploaded syllabus, the mind map still shows the course and displays a message suggesting that the student upload its syllabus for more detailed concepts.
5. When the student adds a new course or uploads a new syllabus, the student can regenerate the mind map to include it.

## User Story 3: Draft a Networking Cold Email

As a student, I want the assistant to draft a cold email to a professor or professional so that I can reach out for networking or opportunities.

### Acceptance Criteria

1. The student can enter the recipient's name, role, and the purpose of the email.
2. The assistant displays a draft email with a subject line and body.
3. If the purpose of the email is missing, the system displays an error message.
4. The student can edit the draft and copy it.
5. Each assistant request counts toward the Pro monthly AI message limit (currently 200, shared with the AI Syllabus Review Chatbot). When a Pro student reaches the limit, the system blocks new requests and displays the date when the limit resets.

## MVC Components

### Models

1. **SavedProject** (new): `user_id`, `title`, `description`, and `skills`.
   - `belongs_to :user`. Only the student who saved a project can see it.
   - Validation: `title` cannot be blank.
2. **MindMap** (new): `user_id` and `data:json`, which stores the courses, their main concepts, and the links between related concepts.
   - `belongs_to :user`. Each student has one mind map, and regenerating it replaces `data`.
3. **AssistantRequest** (new): `user_id`, `kind` (`project_recommendations`, `mind_map`, or `cold_email`), and `status` (`answered` or `failed`).
   - Used to count assistant requests toward the monthly AI message limit. Failed requests are not counted.
4. **User**
   - Uses `subscription_tier` (from the Syllabus Upload feature).
   - `can_use_assistant?` method that returns true only for Pro students.
   - `ai_messages_left` method that subtracts the student's answered chat messages and answered assistant requests this month from the limit of 200.
   - `has_many :saved_projects`, `has_one :mind_map`, and `has_many :assistant_requests`.
5. **Course** and **Syllabus** (from other features)
   - The mind map reads the student's courses from their course list and uses the completed syllabus of each course to find its main concepts.

### Views

1. `assistants/show.html.erb`: the assistant page with three sections: Project Recommendations, Course Mind Map, and Cold Email. It also shows the student's "Saved Projects" list and "X messages left this month". A Free student sees an upgrade message instead of the three sections.
2. `project_recommendations/_form.html.erb` and `project_recommendations/create.turbo_stream.erb`: a form with a resume PDF field and a skills field, and the list of recommended projects. Each project shows its title, description, and the skills it would add, with a "Save Project" button.
3. `mind_maps/show.html.erb`: draws the mind map from `data` with a Stimulus controller. Courses without a syllabus show a message suggesting the student upload one. It has a "Regenerate Mind Map" button. If the student has no courses, it shows a message asking them to add courses first.
4. `cold_emails/new.html.erb` and `cold_emails/create.turbo_stream.erb`: a form with the recipient's name, role, and purpose, and the draft email with a subject line and body in editable text fields and a "Copy" button.

### Controllers

All of these controllers use `before_action :authenticate_user!` (Devise) and a check that redirects Free students to the assistant page with the upgrade message. The controllers that call Gemini also check the monthly AI message limit before calling it.

1. **AssistantsController** (new): `show` (`GET /assistant`) displays the assistant page.
2. **ProjectRecommendationsController** (new): `create` (`POST /assistant/project_recommendations`) checks that a resume PDF or skills were given, and that the file is a PDF, then displays the recommendations.
3. **SavedProjectsController** (new): `create` (`POST /assistant/saved_projects`) saves a recommended project for the current student.
4. **MindMapsController** (new): `show` (`GET /assistant/mind_map`) displays the mind map, and `create` (`POST /assistant/mind_map`) builds or regenerates it.
5. **ColdEmailsController** (new): `new` (`GET /assistant/cold_emails/new`) and `create` (`POST /assistant/cold_emails`), which shows an error when the purpose is missing.

### Other Components

1. **CareerAssistant** (service in `app/services`): sends requests to the Gemini API for project recommendations (from a resume PDF or a list of skills), mind map concepts (from the courses and their syllabi), and cold email drafts, and parses the structured JSON responses. Like the other Gemini services, its client can be swapped for a fake in the Cucumber tests.
2. A `clipboard` Stimulus controller for the "Copy" button on the draft email.

## Out of Scope

1. Sending the cold email. The assistant only drafts it, and the student sends it from their own email account.
2. Adding or editing courses is handled by the Course Catalog & Filtering feature, and uploading syllabi is handled by the Syllabus Upload & Event Extraction feature.
3. Writing, editing, or formatting the student's resume. The assistant only reads the resume to recommend projects.
