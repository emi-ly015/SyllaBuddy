# Course Catalog & Filtering

## User Story 1: Add a course to my semester

**As a** student
**I want to** add a course to my current semester
**So that** I can keep track of everything I am taking

**Acceptance criteria**

- From my courses page, I can click "Add Course", enter a course name, course
  code, subject, and meeting times, and save it. The course appears in my
  current semester.
- If I leave the course name or course code blank, the course is not saved and
  I see an error such as "Course name can't be blank."
- If I add a course I already have in the same semester, no duplicate is created
  and I see "You have already added this course."
- I can save a course without meeting times.
- If I add a course that already exists in the catalog (same course code), I am
  added to the existing course instead of creating a second one.

## User Story 2: Update or remove a course

**As a** student
**I want to** change or remove a course on my list
**So that** my courses stay accurate when my plans change

**Acceptance criteria**

- I can edit a course's meeting times, and the page shows the updated details
  with "Course was successfully updated."
- If I save an edit with invalid information (such as a blank course code), I
  see an error and the course keeps its previous details.
- I can remove a course from my semester after confirming, and it disappears
  from my list.
- Removing a course from my list does not remove it for classmates who are
  also taking it.

## User Story 3: Filter my courses by subject

**As a** student
**I want to** filter my courses by subject
**So that** I can quickly find the courses I care about

**Acceptance criteria**

- I can choose a subject (for example, "Computer Science") from a filter, and
  only my courses in that subject are shown.
- If none of my courses match the chosen subject, I see "No courses found."
  rather than an error.
- I can clear the filter to see all of my courses again.
- The subject filter only offers subjects that at least one of my courses
  belongs to.

## User Story 4: View current and previous semesters

**As a** student
**I want to** switch between my current and previous semesters
**So that** I can look back at what I took before

**Acceptance criteria**

- My courses page shows the current semester by default.
- I can choose a previous semester, and only the courses from that semester are
  shown.
- If I have no courses in a semester, I see "No courses this semester."
- The subject filter and the semester choice work together, so I can see only
  Computer Science courses from last spring.
- Courses from previous semesters cannot be edited or removed.

## Out of scope (future work)

- Searching the full university course catalog or importing courses automatically.
- Creating or editing system-wide course information (handled by moderators).
- Syllabus upload and event extraction (covered by Syllabus Upload & Event
  Extraction).

## MVC Outline

### Model(s)

- A `Course` model with `course_name:string`, `course_code:string`,
  `subject:string`, `semester:string` (for example, "Fall 2026"), and
  `timings:string` (optional). It requires a course name and course code.
  Note that `subject` is new, because the filter needs it.
- An `Enrollment` model that links a student to a course, so each student has
  their own list and a course can be shared by many students. It rejects the
  same student being added to the same course twice.
- The existing `User` model gets a `courses` association (the courses a
  student is enrolled in).

### View(s)

- A `courses/index.html.erb` page listing my courses for one semester, with a
  subject filter, a semester selector, and "No courses found." and "No courses
  this semester." messages when empty.
- A `courses/new.html.erb` view with a form for adding a course.
- A `courses/edit.html.erb` view with the same form for updating a course.
- "Edit" and "Remove" buttons on each course in the list (hidden for previous
  semesters).

### Controller(s)

- A `CoursesController` with:
  - `index` to list my courses, applying the subject and semester choices,
  - `new` and `create` to add a course,
  - `edit` and `update` to change a course,
  - `destroy` to remove a course from my list.
  