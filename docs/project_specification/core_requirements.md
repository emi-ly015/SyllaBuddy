# 2.0 Core Requirements
**File: [`docs/project_specification/core_requirements.md`]**

### 2.1 Language / Framework
* **Backend:** Built with **Ruby 3.3.8 on Rails 8.1**. Rails handles all business logic, including role-based access control and subscription tier management, and exposes it through both server-rendered HTML pages for the web client and JSON endpoints for API clients. Core resources (`users`, `courses`, `events`, `friends`, `posts`, `comments`, `chat_messages`, `syllabi`) are modeled as RESTful Rails resources.
* **Frontend Interfaces:**
  * **Web Client:** A server-rendered HTML web app built with Rails views and Hotwire, so pages update without full reloads. Planned pages include a weekly schedule view, course and syllabus management, friend chat, a discussion board with posts and comments, and an AI chatbot widget at the bottom left corner.
  * **Mobile Client (Stretch Goal):** A native mobile app built with Hotwire Native to reuse the Rails web pages. Native-only features, such as push notifications, interact with the backend through the REST API endpoints exposed under `/api/v1/`, authenticating with a JWT.

### 2.2 Role-Based Access Control (RBAC)
CourseFlow uses a 3-tier hierarchical role-based authorization strategy (enforced server-side via the `pundit` gem):

| Role | Hierarchy Level | Capabilities & Access Permissions | Restrictions |
| :--- | :--- | :--- | :--- |
| **Admin** | Level 3 (Highest) | Full system access. Can modify global platform settings, manage all accounts, reassign user roles, delete an account, and manage billing tiers. | None. |
| **Moderator** | Level 2 | Can delete comments and posts from other students, view all student's schedules and events, create/view/edit all courses, and view student's account information. | Cannot modify user roles, or manage billing tiers.  |
| **Student** | Level 1 | Can view enrolled course content, view events, create/edit a post, view other student's posts, participate in discussion forums and update their comments, send friend requests to other users, access the AI messaging assistant, upload/delete course syllabi and view personal schedules. | Cannot view unpublished course content, access personal account information of other students, edit/delete other student's posts and comments, or create/edit system-wide course information. |

### 2.3 Non-Trivial External API Integration
Our application integrates with the **Google Gemini API (Gemini 3.8 Flash)** and the **Google Calendar API** to provide complex, two-way data processing that turns uploaded syllabi into calendar events, with the AI chatbot assistant helping the student review them:

1. **Syllabus Processing Pipeline:** When a student uploads a syllabus PDF, an asynchronous background job (`ActiveJob` via `Solid Queue`) constructs a structured prompt combining the file, the course information, and a JSON schema for the expected output, and sends it to Gemini's structured output endpoint.
2. **Data Parsing & Actions:** Upon receiving the JSON response, Rails validates the extracted exam dates, deadlines, and recitation times, and saves them as `events` records for the student to confirm. The chatbot then asks the student whether the key events were extracted correctly, and its replies are stored as `chat_messages`. Token usage is logged to enforce tier limits and to present clear usage tracking for admins.
3. **Two-Way Processing:** After the student approves the events, they can choose to sync them with the Google Calendar API. The app also subscribes to Google Calendar change notifications, so if the student changes an event in Google Calendar, the change is also reflected on our platform.

### 2.4 Persistent Data Storage & Migrations
* **Database Engine:** PostgreSQL, hosted on the Supabase platform, is the relational database, accessed through ActiveRecord.
* **Schema Design:** The schema includes these tables:
  * `users` (first_name, last_name, email, role, created_at, last_sign_in_at)
  * `courses` (course_name, course_code, semester, timings), linked to users through an `enrollments` join table (many-to-many). This supports "find classmates in the same course."
  * `events` (user_id, course_id, event_name, event_type, start/end time, location, notification_type, notifications_enabled boolean).
  * `friends` (user_id, friend_id, status: pending/active), a many to many relation on `users`.
  * `posts` (user_id, type, title, content) and `comments` (post_id, user_id, body), for classmate discussion and moderation.
  * `chat_messages` (user_id, sender, content, created_at), for AI assistant history.
  * `syllabi` (user_id, course_id, uploaded file via Active Storage), for AI analysis.
* **Migration Strategy:** All database structure modifications are controlled through versioned Rails database migrations (`db/migrate/`). Structural consistency across development, staging, and production environments is enforced via `db/schema.rb` and validated in the continuous integration (CI) pipeline using `bin/rails db:migrate:status`.

### 2.5 Modern Authentication & Security
* **Authentication Mechanics:** Users will securely sign in using either OAuth2.0 through a supported provider such as Google Workspace and GitHub or a local account. 
  * **OAuth 2.0 (SSO):** Supports Single Sign-On via Google Workspace and GitHub OAuth providers using the `omniauth` gem.
  * **Local Account Authentication:** Users can also create an account directly using their email and password. Passwords will be securely hashed, and plain text passwords will never be stored in the databases.
  * **Session Security:**[https://guides.rubyonrails.org/security.html] Rails sessions and secure cookies will be used to maintain authenticated user sessions. 
* **Password Hashing:** Passwords for local accounts will be securely hashed using `bcrypt` through Rails' `has_secure_password`.
* **Security Safeguards:** Rails' build-in security features will be used to help protect users' data and prevent common web attacks. 

### 2.6 Documented RESTful API
* **Architecture:** Formally adheres to REST principles using proper HTTP verbs (`GET`, `POST`, `PUT`/`PATCH`, `DELETE`), predictable resource-oriented URLs (e.g., `POST /api/v1/courses/:course_id/assignments`), and standardized HTTP status codes (`200 OK`, `201 Created`, `400 Bad Request`, `401 Unauthorized`, `403 Forbidden`, `404 Not Found`, `422 Unprocessable Entity`).
* **Automated Documentation:** The API is documented using OpenAPI 3.0 via the `rswag` gem. Request/response specs are defined alongside integration tests, automatically generating interactive Swagger UI documentation hosted live at `/api-docs`.

### 2.7 Subscription Tiers & Feature Toggling
CourseFlow enforces three operational tiers using a feature toggling mechanism (`flipper` gem coupled with custom policy objects):

| Tier | Feature Access | Usage Restrictions / Limits |
| :--- | :--- | :--- |
| **Free Tier** | Basic course enrollment, standard assignment submissions, public discussion boards. | Max 2 active courses; no AI automated grading or advanced analytics; capped at 50 MB total file storage. |
| **Pro Tier** | All Free features + AI automated assignment feedback, exportable gradebooks, live quiz creation. | Max 15 active courses; up to 100 AI grading requests per month; 10 GB file storage. |
| **Enterprise Tier** | All Pro features + unlimited courses/storage, dedicated SSO configuration, real-time audit logging, custom reporting, unlimited AI usage. | Unlimited capacity; priority queue execution for background job processing. |

### 2.8 Usage Tracking or Auditing
- Auditing Mechanism: Uses the audited gem to maintain an immutable log table (audit_logs) recording key system events.

- Tracked Events:

| Auditable Type | Example |
| :--- | :--- |
| User authentication events | Logins, failed attempts, password resets |
| RBAC modifications | Changing user roles or administrative permissions |
| Course & grade updates | Creating/deleting courses, overriding grades, modifying rubrics |
| External API consumption | Tracking OpenAI API token counts per course for billing/usage analysis |

Log data structure: Each log entry captures `user_id`, `action`, `auditable_type`, `auditable_id`, `changes_json`, `ip_address`, and `timestamp`.

---