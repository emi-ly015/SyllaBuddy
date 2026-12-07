Feature: Interactive Timetable & Meeting Scheduling
  As a student
  I want to manage my timetable and invite friends to meetings
  So that I can plan my week and meet up with friends

  Background:
    Given the user "User 1" exists
    And the user "User 2" exists
    And the user "User 3" exists
    And I log in as "User 1"

  # Story 1: Add an event
  Scenario: Add an event to my timetable
    Given I open my timetable
    When I follow the "Add Event" link
    And I set the event "Event name" to "Study Group"
    And I set the event "Start time" to "2026-12-01 10:00"
    And I set the event "End time" to "2026-12-01 11:00"
    And I click the "Save Event" button
    Then the page should show "Event was successfully added."
    And the page should show "Study Group"

  Scenario: Cannot add an event without a name
    Given I open my timetable
    When I follow the "Add Event" link
    And I set the event "Start time" to "2026-12-01 10:00"
    And I set the event "End time" to "2026-12-01 11:00"
    And I click the "Save Event" button
    Then the page should show "Event name can't be blank."

  Scenario: Cannot add an event that ends before it starts
    Given I open my timetable
    When I follow the "Add Event" link
    And I set the event "Event name" to "Study Group"
    And I set the event "Start time" to "2026-12-01 11:00"
    And I set the event "End time" to "2026-12-01 10:00"
    And I click the "Save Event" button
    Then the page should show "End time must be after start time."

  # Story 2: Update an event
  Scenario: Update an event
    Given "User 1" owns the event "Study Group"
    When I open the edit page of the event "Study Group"
    And I set the event "Event name" to "Review Session"
    And I click the "Update Event" button
    Then the page should show "Event was successfully updated."
    And the page should show "Review Session"

  Scenario: Cannot save an update with a blank name
    Given "User 1" owns the event "Study Group"
    When I open the edit page of the event "Study Group"
    And I set the event "Event name" to ""
    And I click the "Update Event" button
    Then the page should show "Event name can't be blank."

  Scenario: Cannot edit another student's event
    Given "User 2" owns the event "Private Meeting"
    When I open the edit page of the event "Private Meeting"
    Then the page should show "You are not allowed to change this event."

  # Story 3: Invite a friend
  Scenario: Invite a friend to a meeting
    Given "User 1" owns the event "Study Group"
    And "User 2" is a friend of "User 1"
    When I invite "User 2" to the event "Study Group"
    Then the page should show "Meeting invitation sent to User 2."

  Scenario: Cannot invite someone who is not my friend
    Given "User 1" owns the event "Study Group"
    When I submit an invitation for "User 3" to the event "Study Group"
    Then the page should show "You can only invite friends."

  Scenario: Cannot send the same invitation twice
    Given "User 1" owns the event "Study Group"
    And "User 2" is a friend of "User 1"
    And "User 1" has invited "User 2" to the event "Study Group"
    When I invite "User 2" to the event "Study Group"
    Then the page should show "Invitation already sent."

  # Story 4: Respond to an invitation
  Scenario: Accept an invitation
    Given "User 2" owns the event "Group Project"
    And "User 2" is a friend of "User 1"
    And "User 2" has invited "User 1" to the event "Group Project"
    And I open my invitations
    When I click "Accept" on the invitation for "Group Project"
    Then my timetable should show "Group Project"

  Scenario: Decline an invitation
    Given "User 2" owns the event "Group Project"
    And "User 2" is a friend of "User 1"
    And "User 2" has invited "User 1" to the event "Group Project"
    And I open my invitations
    When I click "Decline" on the invitation for "Group Project"
    Then my timetable should not show "Group Project"

  Scenario: Respond to an invitation after the event was deleted
    Given "User 2" owns the event "Group Project"
    And "User 2" is a friend of "User 1"
    And "User 2" has invited "User 1" to the event "Group Project"
    And I open my invitations
    And "User 2" deletes the event "Group Project"
    When I click "Accept" on the invitation for "Group Project"
    Then the page should show "This invitation is no longer available."

  Scenario: Delete my own event
    Given "User 1" owns the event "Study Group"
    When I delete the event "Study Group"
    Then the page should show "Event was successfully deleted."
    And my timetable should not show "Study Group"

  Scenario: Cannot delete another student's event
    Given "User 2" owns the event "Private Meeting"
    When I try to delete the event "Private Meeting"
    Then the page should show "You are not allowed to change this event."
  
  Scenario: Accepted meetings stay after the original event is deleted
    Given "User 2" owns the event "Group Project"
    And "User 2" is a friend of "User 1"
    And "User 2" has invited "User 1" to the event "Group Project"
    And I open my invitations
    And I click "Accept" on the invitation for "Group Project"
    When "User 2" deletes the event "Group Project"
    Then my timetable should show "Group Project"

    Scenario: Add an event with a location
    Given I open my timetable
    When I follow the "Add Event" link
    And I set the event "Event name" to "Study Group"
    And I set the event "Start time" to "2026-12-01 10:00"
    And I set the event "End time" to "2026-12-01 11:00"
    And I set the event "Location" to "Room 301"
    And I click the "Save Event" button
    Then the page should show "Event was successfully added."
    And the page should show "Room 301"

  Scenario: A new event that overlaps an existing one is still saved
    Given "User 1" owns the event "Study Group" from "2026-12-01 10:00" to "2026-12-01 11:00"
    And I open my timetable
    When I follow the "Add Event" link
    And I set the event "Event name" to "Lab"
    And I set the event "Start time" to "2026-12-01 10:30"
    And I set the event "End time" to "2026-12-01 11:30"
    And I click the "Save Event" button
    Then the page should show "Event was successfully added."
    And the page should show "This event overlaps with Study Group."
    And the page should show "Lab"

  Scenario: Accepting an invitation that overlaps an event I already have
    Given "User 1" owns the event "Study Group" from "2026-12-01 10:00" to "2026-12-01 11:00"
    And "User 2" owns the event "Group Project" from "2026-12-01 10:30" to "2026-12-01 11:30"
    And "User 2" is a friend of "User 1"
    And "User 2" has invited "User 1" to the event "Group Project"
    And I open my invitations
    When I click "Accept" on the invitation for "Group Project"
    Then the page should show "This event overlaps with Study Group."

