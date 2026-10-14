# 2.0 Core Requirements
**File: [`docs/project_specification/core_requirements.md`]**

### 2.1 Language / Framework
* **Backend:** Built using **Ruby on Rails 7.1+** operating in API-centric mode, serving JSON endpoints for all core application workflows while providing Hotwire-enabled (Turbo/Stimulus) HTML views for standard web access.
* **Frontend Interfaces:**
  * **Web Client:** Server-rendered HTML templates dynamicized with Tailwind CSS and Hotwire to allow reactive UI updates without full page reloads.
  * **Mobile / External Clients:** A decoupled native mobile client (iOS/Android) or single-page app (SPA) interacts exclusively with the backend via secure REST API endpoints exposed under `/api/v1/`.

### 2.2 Role-Based Access Control (RBAC)
CourseFlow uses a 3-tier hierarchical role-based authorization strategy (enforced server-side via the `pundit` gem):

| Role | Hierarchy Level | Capabilities & Access Permissions | Restrictions |
| :--- | :--- | :--- | :--- |
| **Platform Admin** | Level 3 (Highest) | Full system access. Can modify global platform settings, manage institutional accounts, view system-wide audit logs, reassign user roles, and manage billing tiers. | None. |
| **Instructor / TA** | Level 2 | Can create, edit, and archive courses; manage assignments, quizzes, and gradebooks; invite students; trigger automated AI grading tools; and export course usage reports. | Cannot alter system configurations, view platform audit logs outside their assigned courses, or modify user roles. |
| **Student** | Level 1 | Can view enrolled course content, submit coursework, participate in discussion forums, access AI tutoring endpoints, and view personal grades. | Cannot view unpublished course content, access gradebooks of other students, or create/edit course materials. |

### 2.3 Non-Trivial External API Integration
CourseFlow integrates directly with the **OpenAI API (GPT-4o)** to provide complex, two-way data processing for automated assignment assessment and interactive feedback:

1. **Submission Processing Pipeline:** When a student submits a text-based essay or coding assignment, an asynchronous background job (`ActiveJob` via `Sidekiq`) constructs a structured prompt combining the assignment rubric, student response, and historical context.
2. **Two-Way Processing:** The job dispatches an asynchronous API call to OpenAI's structured outputs endpoint.
3. **Data Parsing & Actions:** Upon receiving the JSON response, Rails parses the feedback score and breakdown, persists the generated suggestions into the `assignment_submissions` record, alerts the instructor via webhooks/notifications for review, and updates the student's learning analytics.

### 2.4 Persistent Data Storage & Migrations
* **Database Engine:** PostgreSQL 15+ is used as the relational database engine.
* **Schema Design:** Key entities include `Users`, `Roles`, `Courses`, `Enrollments`, `Modules`, `Assignments`, `Submissions`, `Subscriptions`, and `AuditLogs`.
* **Migration Strategy:** All database structure modifications are controlled through versioned Rails database migrations (`db/migrate/`). Structural consistency across development, staging, and production environments is enforced via `db/schema.rb` and validated in the continuous integration (CI) pipeline using `bin/rails db:migrate:status`.

### 2.5 Modern Authentication & Security
* **Authentication Mechanics:** Users will be able to sign in securely through OAuth 2.0 providers such as Google and GitHub, or through a local account using their email and password. 
  * **OAuth 2.0 (SSO):** Supports Single Sign-On via Google Workspace and GitHub OAuth providers using the `omniauth` gem.
  * **Local Account Authentication:** Users can also create an account directly using their email and password. Passwords will be securely hashed, and plain text passwords will never be stored in the databases.
  * **[Session Security:](https://guides.rubyonrails.org/security.html)** Rails sessions will be maintained using cookies configured with the `HttpOnly`, `Secure`, and appropriately configured `SameSite` attributes. These settings will help protect session cookies from JavaScript access, insecure transmission, and certain cross-site request attacks. JWTs will be used for API authentication where appropriate, with token expiration and signature validation enforced by the backend.
* **Password Hashing:** Passwords for local accounts will be securely hashed using `bcrypt` through Rails' `has_secure_password`.
* **Security Safeguards:** Our app will enforce HTTPS, validate user input, and use Rails' built-in protections against SQL injection, along with protection against cross-site request forgery (CSRF) for cookie authenticated requests. We will also use Pundit to enforce authorization rules and prevent unauthorized access to user data and restricted features.

### 2.6 Documented RESTful API
* **Architecture:** Our app will use Ruby on Rails as an API-only backend, with React for the frontend user interface. The frontend and backend will communicate through RESTful API endpoints using JSON. 
* **HTTP Methods and Resource Routing:** The API will use standard HTTP methods (`GET`, `POST`, `PATCH`, `DELETE`) to retrieve, create, update, and delete resources. Endpoints will follow consistent, resource-oriented URL patterns, such as:
  * `GET /api/v1/users/42`: Retrieve user 42's profile information
  * `POST /api/v1/courses`: Create a new course record
  * `PATCH /api/v1/users/42/events/12`: Update event 12
* **HTTP Responses and Security:** The API will return appropriate HTTP status codes, including 200 OK, 201 Created, 401 Unauthorized, 403 Forbidden, 404 Not Found, and 422 Unprocessable Entity. Authentication and authorization will be enforced by the backend to protect user data and restricted features.
* **Automated Documentation:** Our app will use the `rswag` gem to generate API documentation following the OpenAPI 3.0 specification. We will define API endpoints and expected behavior in `RSpec` request specifications. The documentation will describe HTTP methods, required parameters, quthentication requirements, and expected responses. We will be able to view and test the documented endpoints through Swagger UI at `/api-docs`.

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