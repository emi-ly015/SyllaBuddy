Feature: AI Academic & Career Assistant
  As a Pro student
  I want an assistant that recommends projects, maps what I have learned, and drafts networking emails
  So that I can plan my next steps in school and my career

  Background:
    Given the course "CS-UY 4513" exists
    And the course "CS-UY 2214" exists

  # User Story 1: Get Resume Project Recommendations

  @us1 @happy
  Scenario: Student gets project recommendations from their resume
    Given I am signed in as a "pro" student
    And the assistant will recommend these projects:
      | title                   | description                                    | skills            |
      | Personal Budget Tracker | A web app that tracks spending by category     | React, PostgreSQL |
      | Course Review Bot       | A chatbot that answers questions about a class | Python, REST APIs |
    And I am on the assistant page
    When I upload my resume "resume.pdf"
    Then I should see the following recommended projects:
      | title                   | description                                    | skills            |
      | Personal Budget Tracker | A web app that tracks spending by category     | React, PostgreSQL |
      | Course Review Bot       | A chatbot that answers questions about a class | Python, REST APIs |

  @us1 @happy
  Scenario: Student gets project recommendations from their skills without a resume
    Given I am signed in as a "pro" student
    And the assistant will recommend these projects:
      | title                   | description                                | skills            |
      | Personal Budget Tracker | A web app that tracks spending by category | React, PostgreSQL |
    And I am on the assistant page
    When I enter the skills "Ruby, SQL" and ask for project recommendations
    Then I should see the following recommended projects:
      | title                   | description                                | skills            |
      | Personal Budget Tracker | A web app that tracks spending by category | React, PostgreSQL |

  @us1 @happy
  Scenario: Student saves a recommended project
    Given I am signed in as a "pro" student
    And the assistant will recommend these projects:
      | title                   | description                                | skills            |
      | Personal Budget Tracker | A web app that tracks spending by category | React, PostgreSQL |
    And I am on the assistant page
    And I upload my resume "resume.pdf"
    When I save the project "Personal Budget Tracker"
    Then I should see "Personal Budget Tracker" in my saved projects

  @us1 @sad
  Scenario Outline: Student asks for recommendations without a valid resume or skills
    Given I am signed in as a "pro" student
    And I am on the assistant page
    When I ask for project recommendations with <input>
    Then I should see "<error>"
    And the assistant should not have been called

    Examples:
      | input                   | error                                       |
      | no resume and no skills | Please upload a resume or enter your skills |
      | the file "notes.txt"    | Resume must be a PDF file                   |

  @us1 @edge
  Scenario: Free student cannot use the assistant
    Given I am signed in as a "free" student
    When I go to the assistant page
    Then I should see "Upgrade to Pro"
    And I should not see a "Get Recommendations" button

  @us1 @edge
  Scenario: Student does not see projects saved by another student
    Given another student has saved the project "Chat App"
    And I am signed in as a "pro" student
    When I go to the assistant page
    Then I should not see "Chat App" in my saved projects

  # User Story 2: Build a Course Mind Map

  @us2 @happy
  Scenario: Student builds a mind map from their courses
    Given I am signed in as a "pro" student
    And I have added "CS-UY 4513" to my course list with a completed syllabus
    And I have added "CS-UY 2214" to my course list with a completed syllabus
    And the assistant will find these concepts:
      | course     | concepts                     |
      | CS-UY 4513 | Agile, Testing, Rails        |
      | CS-UY 2214 | Linked Lists, Trees, Testing |
    And the assistant will link these concepts:
      | from  | to           |
      | Rails | Linked Lists |
    And I am on the mind map page
    When I press the "Build Mind Map" button
    Then the mind map should show "CS-UY 4513" with the concepts "Agile, Testing, Rails"
    And the mind map should show "CS-UY 2214" with the concepts "Linked Lists, Trees, Testing"
    And the mind map should link "Rails" and "Linked Lists"

  @us2 @sad
  Scenario: Student with no courses is asked to add courses first
    Given I am signed in as a "pro" student
    When I go to the mind map page
    Then I should see "Add courses to your course list first"
    And I should not see a "Build Mind Map" button

  @us2 @edge
  Scenario: Course without a syllabus is still shown on the mind map
    Given I am signed in as a "pro" student
    And I have added "CS-UY 4513" to my course list with a completed syllabus
    And I have added "CS-UY 2214" to my course list without a syllabus
    And the assistant will find these concepts:
      | course     | concepts              |
      | CS-UY 4513 | Agile, Testing, Rails |
    And I am on the mind map page
    When I press the "Build Mind Map" button
    Then the mind map should show "CS-UY 4513" with the concepts "Agile, Testing, Rails"
    And the mind map should show "CS-UY 2214"
    And I should see "Upload a syllabus for CS-UY 2214 to see more detailed concepts"

  @us2 @edge
  Scenario: Student regenerates the mind map after adding a new course
    Given I am signed in as a "pro" student
    And I have added "CS-UY 4513" to my course list with a completed syllabus
    And I already have a mind map
    And I have added "CS-UY 2214" to my course list with a completed syllabus
    And the assistant will find these concepts:
      | course     | concepts                     |
      | CS-UY 4513 | Agile, Testing, Rails        |
      | CS-UY 2214 | Linked Lists, Trees, Testing |
    And I am on the mind map page
    When I press the "Regenerate Mind Map" button
    Then the mind map should show "CS-UY 2214" with the concepts "Linked Lists, Trees, Testing"

  # User Story 3: Draft a Networking Cold Email

  @us3 @happy
  Scenario: Student drafts a cold email to a professor
    Given I am signed in as a "pro" student
    And the assistant will draft an email with the subject "Research Opportunity in Your Lab" and the body "Dear Professor Smith, I am a student in CS-UY 4513."
    And I am on the cold email page
    When I fill in the recipient "Professor Smith" with the role "Professor" and the purpose "Ask about research opportunities"
    Then I should see the draft subject "Research Opportunity in Your Lab"
    And I should see the draft body "Dear Professor Smith, I am a student in CS-UY 4513."
    And I should see "199 messages left this month"

  @us3 @happy
  Scenario: Student can edit and copy the draft email
    Given I am signed in as a "pro" student
    And the assistant will draft an email with the subject "Research Opportunity in Your Lab" and the body "Dear Professor Smith, I am a student in CS-UY 4513."
    And I am on the cold email page
    And I fill in the recipient "Professor Smith" with the role "Professor" and the purpose "Ask about research opportunities"
    Then the draft subject and body should be editable
    And I should see a "Copy" button

  @us3 @sad
  Scenario: Student does not enter the purpose of the email
    Given I am signed in as a "pro" student
    And I am on the cold email page
    When I fill in the recipient "Professor Smith" with the role "Professor" and the purpose ""
    Then I should see "Purpose can't be blank"
    And the assistant should not have been called

  @us3 @edge
  Scenario: Pro student reaches the monthly AI message limit
    Given I am signed in as a "pro" student
    And I have already used 200 AI messages this month
    And I am on the cold email page
    When I fill in the recipient "Professor Smith" with the role "Professor" and the purpose "Ask about research opportunities"
    Then I should see "You have reached your monthly AI message limit"
    And I should see the date when my message limit resets
    And the assistant should not have been called
