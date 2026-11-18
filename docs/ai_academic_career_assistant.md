# Feature: AI Academic & Career Assistant

## User Story 1: Get Resume Project Recommendations

As a student, I want to get project recommendations based on my resume so that I can build projects that show skills my resume does not have yet.

### Acceptance Criteria

1. When the student uploads their resume as a PDF, the assistant displays a list of recommended projects, each with a title, a short description, and the skills it would add.
2. The recommended projects focus on skills that are not already shown on the student's resume.
3. The student can save a recommended project, and it appears in a private "Saved Projects" list on the assistant page.
4. If the student submits without uploading a resume or entering any skills, or uploads a file that is not a PDF, the system displays an error message.
5. If the student does not have a resume yet, they can enter their skills instead, and the assistant still displays recommendations based on the skills.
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
5. When a Free student reaches the limit of AI chats for the current period, the system blocks new requests and displays a message suggesting an upgrade to Pro.

## Out of Scope

1. Sending the cold email. The assistant only drafts it, and the student sends it from their own email account.
2. Adding or editing courses is handled by the Course Catalog & Filtering feature, and uploading syllabi is handled by the Syllabus Upload & Event Extraction feature.
3. Writing, editing, or formatting the student's resume. The assistant only reads the resume to recommend projects.
