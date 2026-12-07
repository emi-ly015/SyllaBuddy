# Peer Connection
# Charlotte Shi

Feature: Peer Connection

As a student
I want to discover and connect with peers
So that I can expand my academic network

Background:
    Given a student "Alice Smith" exists
    And a student "Steven Li" exists
    And a student "Charlotte Shi" exists

# Story 1: Find Peers by Course

Scenario: Find peers who took the same course
    Given I am signed in as "Alice Smith"
    And a course "CS4513" exists
    And "Alice Smith" is currently enrolled in "CS4513"
    And "Steven Li" is currently enrolled in "CS4513"
    And "Charlotte Shi" previously took "CS4513"
    When I search for the course "CS4513"
    Then I should see "Steven Li"
    And I should see "Charlotte Shi"

# create a new course if its not exist
Scenario: Search for a nonexistent course
    Given I am signed in as "Alice Smith"
    When I search for the course "CS9999"
    Then I should see "Course not found"
    And I should see a link to create a new course

Scenario: No peers found for a course
    Given I am signed in as "Alice Smith"
    And a course "CS4513" exists
    And "Alice Smith" is currently enrolled in "CS4513"
    When I search for the course "CS4513"
    Then I should see "No peers found"


# Story 2: View Profile Visitor History

@wip
Scenario: View profile visitor history
    Given I am signed in as "Alice Smith"
    And "Charlotte Shi" has visited the profile of "Alice Smith"
    When I visit my visitor history page
    Then I should see "Charlotte Shi"

@wip
Scenario: Cannot access another student's visitor history
    Given I am signed in as "Alice Smith"
    When I visit the visitor history page of "Charlotte Shi"
    Then I should see "Access denied"

@wip
Scenario: Empty visitor history
    Given I am signed in as "Alice Smith"
    When I visit my visitor history page
    Then I should see "No profile visitors yet"


# Story 3: Initiate Networking

Scenario: Connect with a peer from course search results
    Given I am signed in as "Alice Smith"
    And a course "CS4513" exists
    And "Alice Smith" is currently enrolled in "CS4513"
    And "Steven Li" is currently enrolled in "CS4513"
    When I search for the course "CS4513"
    And I follow the profile link of "Steven Li"
    And I press the "Add Friend" button
    Then I should see "Friend request sent to Steven Li."

Scenario: Exclude myself from course search results
    Given I am signed in as "Alice Smith"
    And a course "CS4513" exists
    And "Alice Smith" is currently enrolled in "CS4513"
    And "Steven Li" is currently enrolled in "CS4513"
    When I search for the course "CS4513"
    Then I should not see "Alice Smith" in the peer search results

Scenario: Display existing friendship status
    Given I am signed in as "Alice Smith"
    And "Alice Smith" and "Steven Li" are friends
    And a course "CS4513" exists
    And "Alice Smith" is currently enrolled in "CS4513"
    And "Steven Li" is currently enrolled in "CS4513"
    When I search for the course "CS4513"
    Then I should see "Friends" next to "Steven Li"
    And I should not see "Add Friend" next to "Steven Li"