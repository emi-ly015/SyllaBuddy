Feature: AI Syllabus Review Chatbot
  As a student
  I want to review and fix the events extracted from my syllabus by chatting with a chatbot
  So that my course calendar is correct without editing each event by hand

  Background:
    Given the course "CS-UY 4513" exists

  # User Story 1: Review Extracted Events with the Chatbot

  @us1 @happy
  Scenario: Chatbot lists the extracted events and asks whether they are correct
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title                | date       | time     | type     |
      | Midterm Exam         | 2026-10-15 | 10:00 AM | exam     |
      | Project Proposal Due | 2026-09-30 | 11:59 PM | deadline |
    When I open the review chat for my latest syllabus
    Then the chatbot should say "Are these events correct?"
    And I should see the following events:
      | title                | date       | time     | type     |
      | Midterm Exam         | 2026-10-15 | 10:00 AM | exam     |
      | Project Proposal Due | 2026-09-30 | 11:59 PM | deadline |

  @wip @us1 @happy
  Scenario: Student confirms that all events are correct
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title                | date       | time     | type     |
      | Midterm Exam         | 2026-10-15 | 10:00 AM | exam     |
      | Project Proposal Due | 2026-09-30 | 11:59 PM | deadline |
    And the chatbot will reply "Great, I confirmed all of your events." and make these changes:
      | action      |
      | confirm_all |
    And I am on the review chat for my latest syllabus
    When I send the message "Yes, they are all correct"
    Then the chatbot should say "Great, I confirmed all of your events."
    And every event should be labeled "Confirmed"

  @us1 @sad
  Scenario: Student cannot open the review chat for another student's syllabus
    Given I am signed in as a "free" student
    And another student has a completed syllabus for "CS-UY 4513"
    When I open the review chat for the other student's syllabus
    Then I should see "You do not have access to this syllabus"
    And I should not see a "Send" button

  @us1 @edge
  Scenario: Chatbot says there is nothing to review when no events were extracted
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with no events
    When I open the review chat for my latest syllabus
    Then the chatbot should say "There are no events to review for this syllabus."

  @us1 @edge
  Scenario: Review chat is not available while the syllabus is still processing
    Given I am signed in as a "free" student
    And I have uploaded "syllabus.pdf" for "CS-UY 4513"
    When I open the review chat for my latest syllabus
    Then I should see "The review chat will be available after extraction finishes"
    And I should not see a "Send" button

  # User Story 2: Fix Incorrect Events Through the Chat

  @wip @us2 @happy
  Scenario: Student asks the chatbot to change an event's date and time
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will reply "I moved the Midterm Exam to October 20 at 2:00 PM." and make these changes:
      | action | title        | date       | time    |
      | update | Midterm Exam | 2026-10-20 | 2:00 PM |
    And I am on the review chat for my latest syllabus
    When I send the message "The midterm is actually on October 20 at 2 PM"
    Then the chatbot should say "I moved the Midterm Exam to October 20 at 2:00 PM."
    And I should see the following events:
      | title        | date       | time    | type |
      | Midterm Exam | 2026-10-20 | 2:00 PM | exam |

  @wip @us2 @happy
  Scenario: Student asks the chatbot to delete an event
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type       |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam       |
      | Recitation   | 2026-09-05 | 2:00 PM  | recitation |
    And the chatbot will reply "I removed the Recitation." and make these changes:
      | action | title      |
      | delete | Recitation |
    And I am on the review chat for my latest syllabus
    When I send the message "There is no recitation this semester, please remove it"
    Then the chatbot should say "I removed the Recitation."
    And I should not see the event "Recitation"
    And I should see the event "Midterm Exam"

  @wip @us2 @happy
  Scenario: Student asks the chatbot to add a missing event
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will reply "I added the Final Exam on December 15 at 9:00 AM." and make these changes:
      | action | title      | date       | time    | type |
      | add    | Final Exam | 2026-12-15 | 9:00 AM | exam |
    And I am on the review chat for my latest syllabus
    When I send the message "You missed the final exam on December 15 at 9 AM"
    Then the chatbot should say "I added the Final Exam on December 15 at 9:00 AM."
    And I should see the following events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
      | Final Exam   | 2026-12-15 | 9:00 AM  | exam |

  @wip @us2 @sad
  Scenario: Chatbot asks for clarification when the request does not match any event
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will reply "I could not find a quiz. Which event do you mean?" and make these changes:
      | action  |
      | clarify |
    And I am on the review chat for my latest syllabus
    When I send the message "Move the quiz to next Friday"
    Then the chatbot should say "Which event do you mean?"
    And I should see the following events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |

  @wip @us2 @edge
  Scenario: Student sends an empty message
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And I am on the review chat for my latest syllabus
    When I send an empty message
    Then I should see "Message cannot be empty"
    And the chatbot should not have been called
    And I should see "10 messages left this month"

  # User Story 3: Message Limits and Chat History

  @wip @us3 @happy
  Scenario: Chat history is saved when the student opens the chat again
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will reply "Thanks, I will remember that."
    And I am on the review chat for my latest syllabus
    And I send the message "Looks good to me"
    When I open the review chat for my latest syllabus again
    Then I should see my message "Looks good to me" in the chat
    And the chatbot should say "Thanks, I will remember that."

  @wip @us3 @happy
  Scenario: Student sees how many messages are left this month
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will reply "Thanks, I will remember that."
    And I am on the review chat for my latest syllabus
    Then I should see "10 messages left this month"
    When I send the message "Everything looks right"
    Then I should see "9 messages left this month"

  @wip @us3 @sad
  Scenario: Chatbot fails to respond and the student tries again
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And the chatbot will fail to respond
    And I am on the review chat for my latest syllabus
    When I send the message "Are these correct?"
    Then I should see "The chatbot could not respond. Please try again."
    And I should see "10 messages left this month"
    And the chatbot will reply "Yes, your events look correct."
    When I send the message "Are these correct?"
    Then the chatbot should say "Yes, your events look correct."
    And I should see "9 messages left this month"

  @wip @us3 @edge
  Scenario: Free student reaches the monthly message limit
    Given I am signed in as a "free" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And I have already sent 10 chatbot messages this month
    When I open the review chat for my latest syllabus
    Then I should see "You have reached your monthly message limit"
    And I should see "Upgrade to Pro"
    And the message box should be disabled

  @wip @us3 @edge
  Scenario: Pro student reaches the monthly message limit
    Given I am signed in as a "pro" student
    And I have a completed syllabus for "CS-UY 4513" with these events:
      | title        | date       | time     | type |
      | Midterm Exam | 2026-10-15 | 10:00 AM | exam |
    And I have already sent 200 chatbot messages this month
    When I open the review chat for my latest syllabus
    Then I should see "You have reached your monthly message limit"
    And I should see the date when my message limit resets
    And I should not see "Upgrade to Pro"
    And the message box should be disabled
