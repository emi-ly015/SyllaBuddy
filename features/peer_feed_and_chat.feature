# Peer Feed & Chat
# Charlotte Shi

Feature: Peer Feed & Chat
  As a student
  I want to share posts and communicate with other students
  So that I can exchange information and connect with peers

  Background:
    Given a student "Alice Smith" exists
    And a student "Bob Jones" exists
    And a student "Steven Li" exists

  # Story 1: Create Posts

  Scenario: Publish a valid post
    Given I am signed in as "Alice Smith"
    And "Alice Smith" and "Bob Jones" are friends
    When I create a post "Does anyone have CS4513 notes?" with "private" visibility
    Then I should see "Post published successfully"
    And the post "Does anyone have CS4513 notes?" should be visible to "Bob Jones"

  Scenario: Cannot publish an empty post
    Given I am signed in as "Alice Smith"
    When I create a post "" with "public" visibility
    Then I should see "Post cannot be empty"
    And no new post should be published by "Alice Smith"

  @wip
  Scenario: Report an inappropriate post
    Given I am signed in as "Alice Smith"
    And "Bob Jones" has published a "public" post "Inappropriate content"
    When I report the post "Inappropriate content" for "Community guidelines violation"
    Then I should see "Report submitted successfully"


  # Story 2: View Personalized Feed

  Scenario: View posts published by friends
    Given I am signed in as "Alice Smith"
    And "Alice Smith" and "Bob Jones" are friends
    And "Bob Jones" has published a "private" post "Software Engineering notes"
    When I visit my feed
    Then I should see "Software Engineering notes"

  Scenario: Cannot see private posts from non-friends
    Given I am signed in as "Alice Smith"
    And "Steven Li" has published a "private" post "Private study notes"
    When I visit my feed
    Then I should not see "Private study notes"

  Scenario: View recommended posts when friends have no posts
    Given I am signed in as "Alice Smith"
    And "Alice Smith" and "Bob Jones" are friends
    And "Steven Li" has published a "public" post "Study tips for finals"
    When I visit my feed
    Then I should see "Study tips for finals"


  # Story 3: Private Messaging

  @wip
  Scenario: Send a private message
    Given I am signed in as "Alice Smith"
    When I send a private message "Would you like to study together?" to "Bob Jones"
    Then I should see "Would you like to study together?"
    And the message "Would you like to study together?" should be visible to "Bob Jones"

  @wip
  Scenario: Cannot send an empty message
    Given I am signed in as "Alice Smith"
    When I send a private message "" to "Bob Jones"
    Then I should see "Message cannot be empty"
    And no message should be sent from "Alice Smith" to "Bob Jones"

  @wip
  Scenario: Reach the free AI suggestion limit
    Given I am signed in as "Alice Smith"
    And "Alice Smith" is a free user
    And "Alice Smith" has reached the AI suggestion limit
    When I request an AI message suggestion for "Bob Jones"
    Then I should see "AI suggestion limit reached"
    When I send a private message "Hello Bob!" to "Bob Jones"
    Then I should see "Hello Bob!"