Feature: Course Catalog & Filtering
  As a student
  I want to manage my courses and filter them by subject and semester
  So that I can keep track of what I am taking

  Background:
    Given the member "User 1" exists
    And the member "User 2" exists
    And I sign in as "User 1"

  # Story 1: Add a course
  Scenario: Add a course to my current semester
    Given I am on my courses page
    When I click on "Add Course"
    And I enter "Intro to Databases" as the "Course name"
    And I enter "CS-UY 4523" as the "Course code"
    And I enter "Computer Science" as the "Subject"
    And I click on "Save Course"
    Then my course list should include "Intro to Databases"

  Scenario: Cannot add a course without a name
    Given I am on my courses page
    When I click on "Add Course"
    And I enter "CS-UY 4523" as the "Course code"
    And I enter "Computer Science" as the "Subject"
    And I click on "Save Course"
    Then the courses page should say "Course name can't be blank."

  Scenario: Cannot add the same course twice in one semester
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
    And I am on my courses page
    When I click on "Add Course"
    And I enter "Intro to Databases" as the "Course name"
    And I enter "CS-UY 4523" as the "Course code"
    And I enter "Computer Science" as the "Subject"
    And I click on "Save Course"
    Then the courses page should say "You have already added this course."

  # Story 2: Update or remove a course
  Scenario: Update a course's meeting times
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
    And I am on my courses page
    When I click on "Edit" for the course "Intro to Databases"
    And I enter "Mon 10:00-11:15" as the "Timings"
    And I click on "Update Course"
    Then the courses page should say "Course was successfully updated."

  Scenario: Shared course details cannot be edited
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
    And I am on my courses page
    When I click on "Edit" for the course "Intro to Databases"
    Then I should not be able to edit "Course name"
    And I should not be able to edit "Course code"
    And I should not be able to edit "Subject"
    But I should be able to edit "Timings"

  Scenario: Removing a course does not remove it for classmates
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
    And "User 2" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
    And I am on my courses page
    When I click on "Remove" for the course "Intro to Databases"
    Then my course list should not include "Intro to Databases"
    And "User 2" should still be taking "Intro to Databases"

  # Story 3: Filter by subject
  Scenario: Filter my courses by subject
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
      | Calculus I         | MA-UY 1024  | Mathematics      | Fall 2026 |
    And I am on my courses page
    When I filter by subject "Computer Science"
    Then my course list should include "Intro to Databases"
    And my course list should not include "Calculus I"

  Scenario: No courses match the chosen subject
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester    |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026   |
      | Calculus I         | MA-UY 1024  | Mathematics      | Spring 2026 |
    And I am on my courses page
    When I filter by subject "Mathematics"
    Then the courses page should say "No courses found."

  Scenario: Clear the subject filter
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester  |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026 |
      | Calculus I         | MA-UY 1024  | Mathematics      | Fall 2026 |
    And I am on my courses page
    And I filter by subject "Computer Science"
    When I clear the filters
    Then my course list should include "Intro to Databases"
    And my course list should include "Calculus I"

  # Story 4: Current and previous semesters
  Scenario: View a previous semester
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester    |
      | Intro to Databases | CS-UY 4523  | Computer Science | Fall 2026   |
      | Calculus I         | MA-UY 1024  | Mathematics      | Spring 2026 |
    And I am on my courses page
    When I switch to the semester "Spring 2026"
    Then my course list should include "Calculus I"
    And my course list should not include "Intro to Databases"

  Scenario: Current semester has no courses
    Given "User 1" has these courses:
      | course_name | course_code | subject     | semester    |
      | Calculus I  | MA-UY 1024  | Mathematics | Spring 2026 |
    When I am on my courses page
    Then the courses page should say "No courses this semester."

  Scenario: Combine the subject filter with a previous semester
    Given "User 1" has these courses:
      | course_name        | course_code | subject          | semester    |
      | Intro to Databases | CS-UY 4523  | Computer Science | Spring 2026 |
      | Calculus I         | MA-UY 1024  | Mathematics      | Spring 2026 |
      | Operating Systems  | CS-UY 3224  | Computer Science | Fall 2026   |
    And I am on my courses page
    When I switch to the semester "Spring 2026"
    And I filter by subject "Computer Science"
    Then my course list should include "Intro to Databases"
    And my course list should not include "Calculus I"
    And my course list should not include "Operating Systems"