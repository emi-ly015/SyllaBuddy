@notifications
Feature: Receive email notifications
    As a signed-in user
    I want to receive notifications about upcoming events and private messages
    So that I can stay informed about my schedule and messages

# User Story 1
# Happy Path
Scenario: Student with event notifications enabled receives an email reminder
    Given I am a signed-in user
    And I have an event "Software Engineering Exam" scheduled for "2026-12-21" at "10:30 AM" in "2 MTC"
    And I am on the notifications settings page
    And I have email notifications for events enabled
    And the current date and time reaches "2026-12-20" at "10:30 AM"
    Then an email notification should be sent to my registered email address
    And the email should contain "Software Engineering Exam"
    And the email should contain "2026-12-21"
    And the email should contain "10:30 AM"
    And the email should contain "2 MTC"

# Sad Path
Scenario: Student with event notifications disabled does not receive an email reminder
    Given I am a signed-in user
    And I have an event "Software Engineering Exam" scheduled for "2026-12-21" at "10:30 AM"
    And I have email notifications for events disabled
    When the current date and time reaches "2026-12-20" at "10:30 AM"
    Then an email notification should not be sent to my registered email address

# Edge Case
Scenario: Canceled event does not trigger a scheduled email reminder
    Given I am a signed-in user
    And I have an event "Midterm Study Group" scheduled for "2026-12-01" at "12:30 PM"
    And I have email notifications for events enabled
    And the event is canceled by the organizers
    When the current date and time reaches "2026-11-30" at "12:30 PM"
    Then an email notification should not be sent to my registered email address

# User Story 2
# Happy Path
Scenario: Pro tier student receives an email summary of their upcoming week's schedule
    Given I am a signed-in user
    And my subscription tier is "Pro"
    And I have an event "Software Engineering Exam" scheduled for "2026-12-21" at "10:30 AM"
    And I have an event "Study Group" scheduled for "2026-12-23" at "1:30 PM"
    And I am on the notifications settings page
    When I press "Enable weekly schedule summaries"
    And the scheduled weekly summary time arrives for the week beginning "2026-12-21"
    Then an email notification should be sent to my registered email address
    And the email should contain "Software Engineering Exam"
    And the email should contain "2026-12-21"
    And the email should contain "10:30 AM"
    And the email should contain "Study Group"
    And the email should contain "2026-12-23"
    And the email should contain "1:30 PM"

# Sad Path
Scenario: Free tier student cannot enable weekly schedule summaries
    Given I am a signed-in user
    And my subscription tier is "Free"
    And I am on the notifications settings page
    When I press "Enable weekly schedule summaries"
    Then I should see an error message indicating that a "Pro" subscription is required
    And weekly schedule summaries should remain disabled for my account

# Edge Case
Scenario: Pro tier student with no upcoming events does not receive a weekly summary email
    Given I am a signed-in user
    And my subscription tier is "Pro"
    And I have weekly schedule summaries enabled
    And I have no events, deadlines, or classes scheduled for the following week
    When the scheduled weekly summary time arrives for the following week
    Then an email notification should not be sent to my registered email address

# User Story 3
# Happy Path
Scenario: Student receives an email notification for a new private message
    Given I am a signed-in user
    And I have email notifications for private messages enabled
    When I receive a private message from "Emily"
    Then an email notification should be sent to my registered email address
    And the email should contain "Emily"
    And the email should contain a link to the message
    When I follow the "View message" link in the email
    Then I should see the message I received

# Sad Path
Scenario: Student with private message email notifications disabled receives the message without an email notification
    Given I am a signed-in user
    And I have email notifications for private messages disabled
    When I receive a private message
    Then an email notification should not be sent to my registered email address
    And the private message should remain accessible in the application

# Edge Case
Scenario: Student opens a private message notification after the sender deletes the message
    Given I am a signed-in user
    And I have email notifications for private messages enabled
    When I receive a private message
    Then an email notification should be sent to my registered email address
    And the email should contain "You have received a new message"
    And the email should contain a link to the message
    When the sender deletes the message
    And I follow the "View message" link in the email
    Then I should see the message "This message has been deleted."