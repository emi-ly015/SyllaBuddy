# 2.0 Core Requirements
**File: [`docs/project_specification/core_requirements.md`]**

### 2.1 Language / Framework
* **Backend:** Built with **Ruby 3.3.8 on Rails 8.1**. Rails handles all business logic, including role-based access control and subscription tier management, and exposes it through both server-rendered HTML pages for the web client and JSON endpoints for API clients. Core resources (`users`, `courses`, `events`, `friends`, `posts`, `comments`, `chat_messages`, `syllabi`) are modeled as RESTful Rails resources.
* **Frontend Interfaces:**
  * **Web Client:** A server-rendered HTML web app built with Rails views and Hotwire, so pages update without full reloads. Planned pages include a weekly schedule view, course and syllabus management, friend chat, a discussion board with posts and comments, and an AI chatbot widget at the bottom left corner.
  * **Mobile Client (Stretch Goal):** A native mobile app built with Hotwire Native to reuse the Rails web pages. Native-only features, such as push notifications, interact with the backend through the REST API endpoints exposed under `/api/v1/`, authenticating with a JWT.

### 2.2 Role-Based Access Control (RBAC)
SyllaBuddy uses a 3-tier hierarchical role-based authorization strategy (enforced server-side via the `pundit` gem):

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
* **Authentication Mechanics:** Users will be able to sign in securely through OAuth 2.0 providers such as Google and GitHub, or through a local account using their email and password. 
  * **OAuth 2.0 (SSO):** Supports Single Sign-On via Google Workspace and GitHub OAuth providers using the `omniauth` gem, connected through Devise.
  * **Local Account Authentication:** Users can also create an account directly using their email and password. Local accounts are managed with the `devise` gem. Passwords will be securely hashed, and plain text passwords will never be stored in the databases.
  * **[Session Security:](https://guides.rubyonrails.org/security.html)** Rails sessions will be maintained using cookies configured with the `HttpOnly`, `Secure`, and appropriately configured `SameSite` attributes. These settings will help protect session cookies from JavaScript access, insecure transmission, and certain cross-site request attacks. JWTs will be used for API authentication where appropriate through the `devise-jwt` gem, with token expiration and signature validation enforced by the backend.
* **Password Hashing:** Passwords for local accounts will be securely hashed using `bcrypt` through Devise.
* **Security Safeguards:** Our app will enforce HTTPS, validate user input, and use Rails' built-in protections against SQL injection, along with protection against cross-site request forgery (CSRF) for cookie authenticated requests. We will also use Pundit to enforce authorization rules and prevent unauthorized access to user data and restricted features.

### 2.6 Documented RESTful API
* **Architecture:** Our app will use Ruby on Rails with Hotwire (Turbo and Stimulus) to handle the frontend user interface. Rails will render HTML pages, while Hotwire will enable dynamic updates without requiring a separate frontend framework. The application will also provide RESTful API endpoints using JSON for external integrations and programmatic access. 
* **HTTP Methods and Resource Routing:** The API will use standard HTTP methods (`GET`, `POST`, `PATCH`, `DELETE`) to retrieve, create, update, and delete resources. Endpoints will follow consistent, resource-oriented URL patterns, such as:
  * `GET /api/v1/users/42`: Retrieve user 42's profile information
  * `POST /api/v1/courses`: Create a new course record
  * `PATCH /api/v1/users/42/events/12`: Update event 12
* **HTTP Responses and Security:** The API will return appropriate HTTP status codes, including 200 OK, 201 Created, 401 Unauthorized, 403 Forbidden, 404 Not Found, and 422 Unprocessable Entity. Authentication and authorization will be enforced by the backend to protect user data and restricted features.
* **Automated Documentation:** Our app will use the `rswag` gem to generate API documentation following the OpenAPI 3.0 specification. We will define API endpoints and expected behavior in `RSpec` request specifications. The documentation will describe HTTP methods, required parameters, quthentication requirements, and expected responses. We will be able to view and test the documented endpoints through Swagger UI at `/api-docs`.

### 2.7 Subscription Tiers & Feature Toggling

Our app has two subscription tiers: **Free** and **Pro**. Our key features that are cheap to run and help students connect with each other (scheduling, friends, classmate discovery, posts and comments) are free for everyone. Features that cost us money every time they are used (AI replies from Gemini and text messages) are limited on the Free tier and expanded on the Pro tier.


| Feature | Free Tier | Pro Tier |
| :--- | :--- | :--- |
| **Courses and events** | Full access | Full access |
| **Events on calendar** | Full access | Full access |
| **Friends and meeting invitations** | Full access | Full access |
| **Same-course classmate finder** | Full access | Full access |
| **Posts and comments** | Full access | Full access |
| **Google Calendar sync** | Full access | Full access |
| **Notifications** | Email only | Email and text message (SMS), with custom reminder times |
| **Weekly schedule summary** | Not included | Included |
| **AI chatbot** | 10 messages per month; resume review only | 200 messages per month; all AI features |
| **AI project suggestions and course mind map** | Not included | Included |
| **Cold-email drafts for research outreach** | Not included | Included |
| **Profile review record ("who viewed me")** | Total view count only | Full list of names |


Each user's tier is stored on the `users` table in two extra columns: `tier` (`free` or `pro`, set to `free` by default) and `stripe_customer_id`. All of the rules live in one plan settings file in our Rails code called `PLAN_LIMITS`, for example `free: { ai_messages_per_month: 10, sms: false }` and `pro: { ai_messages_per_month: 200, sms: true }`. Two helper methods on the `User` model read from this file: `user.can?(:sms)` answers yes/no questions ("is this feature allowed?"), and `user.within_limit?(:ai_messages_per_month)` answers counting questions ("has this user reached their limit?"). Because every check reads from the same file, a limit can be changed in one place without editing any other code. Login is handled by Devise (a Ruby gem for user accounts) together with its Devise-JWT add-on. After a student logs in, their browser receives a login token (JWT), a small piece of signed text that proves who they are, and sends it with every request. The token only identifies the user and does not contain their tier, so on every request the server uses it to find the user and reads their current `tier` from the database. This means an upgrade or cancellation takes effect on the very next request, with no need to log in again.


Yes/no features (text messages, weekly summary, mind map, project suggestions, cold-email drafts, full "who viewed me" list) are checked with `user.can?`. For example, our notification code checks this before sending any text message, so Free users never trigger an SMS and we never pay for one. The counted feature, AI messages, is checked by counting the user's rows in the `chat_messages` table created since the start of the current month. If the count has reached the limit in `PLAN_LIMITS`, the request is blocked. Because "this month" is worked out from each message's timestamp, the monthly limit resets on its own, so no extra tables or scheduled jobs are needed. These checks run in a `before_action`, a check that runs first and can stop a request before it is handled. The check uses Pundit, a Ruby gem (a shareable, installable package of code) that keeps permission rules ("who is allowed to do what") in small, separate files called policies. For example, `POST /api/v1/chat_messages` checks the AI message count *before* calling Gemini, so we never pay for a message that is over the limit, and it also checks that Free users only request resume review. A blocked request returns a `403 Forbidden` error with a message like `{ "error": "limit_reached", "feature": "ai_messages", "upgrade_required": true }`, which the React frontend uses to show an "Upgrade to Pro" prompt. The frontend also calls `GET /api/v1/users/me` to get the user's tier and allowed features, so it can gray out locked features in advance. This only affects what the user sees, because the server makes the final decision on every request.


Payments are handled by Stripe, a payment service. When a student pays for Pro, cancels, or changes their plan, Stripe automatically sends a message (webhook) to our server at `POST /api/v1/webhooks/stripe`. Our server reads the message and updates the user's `tier` column to `free` or `pro`, so upgrades and cancellations take effect without any manual work. Since anyone on the internet could try to send a fake "payment completed" message to this address, we only accept messages that carry Stripe's secret signature. We check the signature using a secret key kept in an environment variable (a private setting stored outside our code) and reject anything that doesn't match. We store only Stripe's customer ID in our database, never card numbers, because card details are handled entirely by Stripe. If a user downgrades from Pro to Free, Pro-only features are blocked on their next request and their monthly AI limit drops to 10, but all of their existing data (courses, events, friends, chat history) is kept.


### 2.8 Usage Tracking or Auditing
- Auditing Mechanism: Uses the audited gem to maintain an immutable log table (audit_logs) recording key system events.

- Tracked Events:

| Auditable Type | Example |
| :--- | :--- |
| User authentication events | Logins, failed attempts, password resets |
| RBAC modifications | Changing user roles or administrative permissions, updating tier status, modifying permissions |
| Course & grade updates | Creating/deleting course catalog items, changes to schedules, or platform admin overrides |
| External API consumption | Log prompt_tokens and candidates_tokens, and the total token count based on student requests such as AI project suggestions, cold email drafts, tokens are restricted based on tier availability (Free, Pro) |
| Platform Moderatation | Flag, review, and remove posts, comments, or chat messages which are content violations, issue warnings to users, ban repeat offenders |

Log data structure: Each log entry captures `user_id`, `action`, `auditable_type`, `auditable_id`, `changes_json`, `ip_address`, and `timestamp`.

---