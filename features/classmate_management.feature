@wip
Feature: Classmate Management
  As a student
  I want to send, accept, and manage friend requests
  So that I can connect with classmates and see their timetables

  Background:
    Given a student "User 1" exists
    And a student "User 2" exists
    And a student "User 3" exists
    And I am signed in as "User 1"

  # Story 1: Send a friend request
  Scenario: Send a friend request
    Given I visit the profile page of "User 2"
    When I press the "Add Friend" button
    Then I should see "Friend request sent to User 2."

  Scenario: Cannot send a friend request to myself
    When I submit a friend request for "User 1"
    Then I should see "You cannot send a friend request to yourself."

  Scenario: Cannot send a duplicate friend request
    Given "User 1" has sent "User 2" a friend request
    When I submit a friend request for "User 2"
    Then I should see "Request already pending."

  # Story 2: Respond to incoming friend requests
  Scenario: Accept a friend request
    Given "User 2" has sent "User 1" a friend request
    And I visit the friends page
    When I press "Accept" next to "User 2"
    Then I should see "User 2" in the "friends" list
    And I should not see "User 2" in the "incoming requests" list

  Scenario: Cannot respond to a request sent to someone else
    Given "User 2" has sent "User 3" a friend request
    When I accept the friend request from "User 2" to "User 3"
    Then I should see "You are not allowed to respond to this request."

  Scenario: Sender cancels the request before I respond
    Given "User 2" has sent "User 1" a friend request
    And I visit the friends page
    And "User 2" cancels the friend request to "User 1"
    When I press "Accept" next to "User 2"
    Then I should see "This request is no longer available."

  # Story 3: View a friend's timetable
  Scenario: View a friend's timetable
    Given "User 1" and "User 2" are friends
    And "User 2" has an event "CS Midterm"
    And I visit the friends page
    When I follow "View Timetable" next to "User 2"
    Then I should be on the timetable page of "User 2"
    And I should see "CS Midterm"

  Scenario: Cannot view a non-friend's timetable
    When I visit the timetable page of "User 3"
    Then I should see "You must be friends to view this timetable."

  Scenario: Friend with no events shows an empty timetable
    Given "User 1" and "User 2" are friends
    When I visit the timetable page of "User 2"
    Then I should see "No events this week"

  # Story 4: Remove a friend
  Scenario: Remove a friend
    Given "User 1" and "User 2" are friends
    And I visit the friends page
    When I press "Remove" next to "User 2"
    Then I should not see "User 2" in the "friends" list

  Scenario: Cannot remove a student who is not my friend
    When I try to remove "User 3" as a friend
    Then I should see "You are not friends with User 3."

  Scenario: Send a new friend request after removal
    Given "User 1" and "User 2" are friends
    And I visit the friends page
    And I press "Remove" next to "User 2"
    When I visit the profile page of "User 2"
    And I press the "Add Friend" button
    Then I should see "Friend request sent to User 2."