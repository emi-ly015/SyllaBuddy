Feature: Syllabus Upload & Event Extraction
  As a student
  I want to upload my course syllabus as a PDF and see the events extracted from it
  So that I do not have to enter important course dates by hand

  Background:
    Given the course "CS-UY 4513" exists

  # User Story 1: Upload Syllabus

  @us1 @happy
  Scenario: Student uploads a valid syllabus PDF
    Given I am signed in as a "free" student
    And I am on the upload syllabus page
    When I upload the file "syllabus.pdf" for "CS-UY 4513"
    Then I should be on the status page for my latest syllabus
    And I should see the status "Processing"
    And an extraction job should be queued for my latest syllabus

  @us1 @sad
  Scenario Outline: Student uploads a file that is not a valid PDF
    Given I am signed in as a "free" student
    And I am on the upload syllabus page
    When I upload the file "<file>" for "CS-UY 4513"
    Then I should see "<error>"
    And I should still be on the upload syllabus page
    And no syllabus should be saved

    Examples:
      | file          | error                          |
      | notes.txt     | Syllabus must be a PDF file    |
      | empty.pdf     | The PDF file is empty          |
      | corrupted.pdf | The PDF file could not be read |

  @us1 @sad
  Scenario: Visitor who is not signed in cannot upload a syllabus
    Given I am not signed in
    When I go to the upload syllabus page
    Then I should be on the sign-in page

  @us1 @edge
  Scenario: Student uploads a PDF larger than 10 MB
    Given I am signed in as a "free" student
    And I am on the upload syllabus page
    When I upload an 11 MB PDF for "CS-UY 4513"
    Then I should see "Syllabus must be 10 MB or smaller"
    And no syllabus should be saved

  @us1 @edge
  Scenario: Free student reaches the monthly upload limit
    Given I am signed in as a "free" student
    And I have already uploaded 3 syllabi this month
    And I am on the upload syllabus page
    When I upload the file "syllabus.pdf" for "CS-UY 4513"
    Then I should see "You have reached your monthly upload limit"
    And I should see "Upgrade to Pro"
    And I should still have 3 syllabi this month

  @us1 @edge
  Scenario: Pro student can upload more than the Free limit
    Given I am signed in as a "pro" student
    And I have already uploaded 3 syllabi this month
    And I am on the upload syllabus page
    When I upload the file "syllabus.pdf" for "CS-UY 4513"
    Then I should see the status "Processing"
    And I should have 4 syllabi this month

  @us1 @edge
  Scenario: Pro student reaches the monthly upload limit
    Given I am signed in as a "pro" student
    And I have already uploaded 15 syllabi this month
    And I am on the upload syllabus page
    When I upload the file "syllabus.pdf" for "CS-UY 4513"
    Then I should see "You have reached your monthly upload limit"
    And I should see the date when my upload limit resets
    And I should not see "Upgrade to Pro"
    And I should still have 15 syllabi this month

  # User Story 2: View Extraction Status

  @us2 @happy
  Scenario: Student sees the Processing status while extraction is running
    Given I am signed in as a "free" student
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction has not finished yet
    When I go to the status page for my latest syllabus
    Then I should see the status "Processing"

  @us2 @happy
  Scenario: Student sees the Completed status when extraction succeeds
    Given I am signed in as a "free" student
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction finishes successfully
    When I go to the status page for my latest syllabus
    Then I should see the status "Completed"

  @us2 @sad
  Scenario: Student sees the Failed status and can retry when extraction fails
    Given I am signed in as a "free" student
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction fails
    When I go to the status page for my latest syllabus
    Then I should see the status "Failed"
    And I should see "We could not extract events from this syllabus"
    And I should see a "Retry" button

  @us2 @edge
  Scenario: Retry button is hidden while a retried extraction is processing
    Given I am signed in as a "free" student
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction fails
    And I am on the status page for my latest syllabus
    When I press the "Retry" button
    Then I should see the status "Processing"
    And I should not see a "Retry" button
    And only one extraction job should be queued for my latest syllabus

  # User Story 3: View Extracted Events

  @us3 @happy
  Scenario: Student views the events extracted from the syllabus
    Given I am signed in as a "free" student
    And Gemini will extract the following events:
      | title                | date       | time     | type       |
      | Midterm Exam         | 2026-10-15 | 10:00 AM | exam       |
      | Project Proposal Due | 2026-09-30 | 11:59 PM | deadline   |
      | Recitation           | 2026-09-05 | 2:00 PM  | recitation |
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction finishes successfully
    When I go to the status page for my latest syllabus
    Then I should see the following events:
      | title                | date       | time     | type       |
      | Midterm Exam         | 2026-10-15 | 10:00 AM | exam       |
      | Project Proposal Due | 2026-09-30 | 11:59 PM | deadline   |
      | Recitation           | 2026-09-05 | 2:00 PM  | recitation |
    And every event should be labeled "Unconfirmed"

  @us3 @sad
  Scenario: Student uploads a PDF that is not a syllabus
    Given I am signed in as a "free" student
    And Gemini will extract no events
    And I have uploaded "not_a_syllabus.pdf" for "CS-UY 4513"
    And the extraction finishes successfully
    When I go to the status page for my latest syllabus
    Then I should see "No events found"

  @us3 @edge
  Scenario: An extracted event with missing fields is marked for review
    Given I am signed in as a "free" student
    And Gemini will extract the following events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
      | Final Exam   |            |          | exam |
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction finishes successfully
    When I go to the status page for my latest syllabus
    Then the event "Final Exam" should be labeled "Needs review"
    And the event "Midterm Exam" should not be labeled "Needs review"

  @us3 @edge
  Scenario: An extracted event without a title is still shown for review
    Given I am signed in as a "free" student
    And Gemini will extract the following events:
      | title | date       | time     | type |
      |       | 2026-11-20 | 10:00 AM | quiz |
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    And the extraction finishes successfully
    When I go to the status page for my latest syllabus
    Then I should see "Completed"
    And I should see "Needs review"
