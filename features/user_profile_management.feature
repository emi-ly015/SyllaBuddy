# User Profile Management
# Charlotte Shi

Feature: User Profile Management
    As a student
    I want to manage my personal profile
    So that I can keep my information up to date and control my privacy

Background:
    Given a student "Alice Smith" exists
    And I am signed in as "Alice Smith"

# User Story 1

Scenario: Successfully update academic information
    When I update my academic information to "NYU", "CS", and "Junior"
    Then my profile should display "NYU", "CS", and "Junior"
    And I should see the message "Profile updated successfully"

Scenario: Display existing academic information in the edit form
    Given my academic information is "NYU", "CS", and "Junior"
    When I open my profile edit form
    Then the "School" field should still contain "NYU"
    And the "Major" field should still contain "CS"
    And the "Academic Year" field should still contain "Junior"

Scenario: Reject academic information with a blank School
    Given my academic information is "NYU", "CS", and "Junior"
    When I update my academic information to "", "Math", and "Senior"
    Then I should see the error message "School cannot be blank!"
    And my saved academic information should be "NYU", "CS", and "Junior"

Scenario: Successfully update profile without academic year 
    Given my academic information is "NYU", "CS", and "Junior"
    When I update my academic information to "NYU", "Math", and ""
    Then my saved academic information should be "NYU", "Math", and ""
    And I should see the message "Profile updated successfully"

# User Story 2
@wip
Scenario: Successfully update display name
    Given my display name is "Charlotte"
    When I update my display name to "CharlotteCS"
    Then my profile should display the name "CharlotteCS"

@wip
Scenario Outline: Successfully upload a profile picture
    When I upload a profile picture named "<filename>"
    Then my profile should display the uploaded profile picture

    Examples:
        | filename  |
        | myPic.jpg |
        | myPic.png |

@wip
Scenario: Reject an empty display name
    Given my display name is "Charlotte"
    When I update my display name to ""
    Then I should see the error message "Display name cannot be blank"
    And my saved display name should remain "Charlotte"

@wip
Scenario: Reject a whitespace-only display name
    Given my display name is "Charlotte"
    When I update my display name to " "
    Then I should see the error message "Display name cannot be blank"
    And my saved display name should remain "Charlotte"

@wip
Scenario: Reject an unsupported profile picture file type
    Given my current profile picture is "myPic.jpg"
    When I upload a profile picture named "invalid.pdf"
    Then I should see the error message "Invalid file type"
    And my current profile picture should remain "myPic.jpg"

@wip
Scenario: Display a default avatar
    Given I have not uploaded a profile picture
    When I view my profile
    Then my profile should display the default avatar

# User Story 3
@wip
Scenario: Display mutual friends when visibility is enabled
    Given a student "Charlotte Shi" exists
    And a student "Steven Li" exists
    And a student "Emily Feng" exists
    And "Alice Smith" and "Steven Li" are friends
    And "Charlotte Shi" and "Steven Li" are friends
    And "Alice Smith" and "Emily Feng" are friends
    And "Alice Smith" has enabled mutual friends visibility
    When I am signed in as "Charlotte Shi"
    And I visit the profile page of "Alice Smith"
    Then I should see "Steven Li" in the "mutual friends" list
    And I should not see "Emily Feng" in the "mutual friends" list

@wip
Scenario: Hide mutual friends when visibility is disabled
    Given a student "Charlotte Shi" exists
    And a student "Steven Li" exists
    And "Alice Smith" and "Steven Li" are friends
    And "Charlotte Shi" and "Steven Li" are friends
    And "Alice Smith" has disabled mutual friends visibility
    When I am signed in as "Charlotte Shi"
    And I visit the profile page of "Alice Smith"
    Then I should not see the mutual friends list

@wip
Scenario: Update mutual friends visibility settings
    Given "Alice Smith" has enabled mutual friends visibility 
    When I open my profile edit form
    Then I should see the mutual friends visibility option
    When I disable mutual friends visibility
    Then my mutual friends visibility preference should be disabled

@wip
Scenario: Reject unauthorized visibility updates
    Given a student "Charlotte Shi" exists
    And "Alice Smith" has enabled mutual friends visibility
    When I am signed in as "Charlotte Shi"
    And I attempt to disable mutual friends visibility for "Alice Smith"
    Then the request should be denied
    And "Alice Smith" should still have mutual friends visibility enabled

@wip
Scenario: Display a message when there are no mutual friends
    Given a student "Charlotte Shi" exists
    And "Alice Smith" has enabled mutual friends visibility
    When I am signed in as "Charlotte Shi"
    And I visit the profile page of "Alice Smith"
    Then I should see "No mutual friends"



