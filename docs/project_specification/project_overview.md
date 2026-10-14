# 1.0 Project Overview
**File: [`docs/project_specification/project_overview.md`]**

**SyllaBuddy** is a SaaS course management system for NYU students. In the application, a can student upload a course syllabus PDF, and the platform turns it into calendar events automatically. Gemini extracts exam dates, deadlines, and recitation times. An AI chatbot then walks the student through the results to confirm they are correct, and the student can sync the confirmed events to Google Calendar. Changes made in Google Calendar are also reflected on SyllaBuddy. Beyond scheduling, SyllaBuddy helps students connect with each other and plan for their careers. Students can find classmates in the same courses and add friends. They can view each other's timetables, send meeting invitations, share experiences and opportunities through posts and comments. An AI academic/career assistant can also suggest resume projects and build course mind maps.

### Target Users
1. **Administrators:** Manage global platform settings, billing tiers, administer user accounts by reassigning roles, and deleting accounts.
2. **Moderators:** Manage community by deleting inappropriate posts/comments, create, edit, and view courses, view student schedules and events, and account information.
3. **Students:** Manage their courses and personal events in a weekly schedule, upload syllabi, review the extracted events with the AI chatbot, sync events to Google Calendar, connect with friends and classmates, and post/comment on discussion boards.

### System Scope & Technical Context
SyllaBuddy is built with Ruby on Rails, which serves server-rendered HTML pages using Hotwire to the web client and JSON endpoints under `/api/v1/` to API clients. The platform incorporates hierarchical Role-Based Access Control (Administrators, Moderator, Student), a relational PostgreSQL database managed with Rails migrations, sign-in through OAuth 2.0 or a local account, with JWTs for API clients, two subscription tiers where features that have a cost per use (AI replies and SMS notifications), and two external API integrations: Google Gemini and Google Calendar.