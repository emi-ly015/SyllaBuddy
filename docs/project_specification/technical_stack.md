# 3.0 Technical Stack Component Listing, Description, and Rationale

| Component | Technology | Rationale |
|---|---|---|
| Authentication | OmniAuth (Google, GitHub), has_secure_password (bcrypt), Pundit | OmniAuth provides OAuth 2.0 single sign-on through Google Workspace and GitHub. Local accounts hash passwords with bcrypt through `has_secure_password`, so plain text passwords are never stored. The web client uses secure Rails session cookies, and JWTs authenticate API clients. Pundit controls what each role (admin, moderator, student) is allowed to do. |
| Testing Framework | RSpec | RSpec is used to write automated tests with readable syntax. It is also required by rswag to generate the API documentation. |
| API Documentation | rswag (OpenAPI 3.0) | rswag automatically generates API documentation from our RSpec tests, so the docs stay up to date with the code. The docs are available as an interactive web page at `/api-docs`. |
| External API | Google Gemini API (Gemini 3.8 Flash), Google Calendar API | Gemini's structured output endpoint extracts exam dates, deadlines, and recitation times from uploaded syllabi, and generates the responses of the AI chatbot that helps students review them. The Google Calendar API syncs approved events to students' calendars, and changes made in Google Calendar are also reflected on our platform. |
| Deployment / Hosting | Heroku | Heroku makes deployment simple with one command (`git push heroku main`) and supports Rails directly. It also runs the Solid Queue background jobs, and the team already used it in course assignments. |
