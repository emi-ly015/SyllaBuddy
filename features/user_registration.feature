@wip
Feature: Create an account
    As a new user
    I want to create an account
    So that I can save my preferences and access personalized features

# User story 1: Email and Password Registration
# Happy path
Scenario: User creates an account with valid information
    Given I am not a signed-in user
    And I am on the registration page
    When I fill in "Email" with "el4100@nyu.edu"
    And I fill in "Password" with "password123"
    And I press "Create Account"
    Then I should be on the application's homepage
    And I should see the message "Account was successfully created"

# Sad Path
Scenario: User creates an account with an email that matches an existing account's email
    Given I am not a signed-in user
    And an account with the email "e.lopez@nyu.edu" already exists
    And I am on the registration page
    When I fill in "Email" with "e.lopez@nyu.edu"
    And I fill in "Password" with "password123"
    And I press "Create Account"
    Then I should see the error message "An account with this email already exists"

# Edge Case
Scenario: User attempts to register with an existing email using different capitalization
    Given I am not a signed-in user
    And an account with the email "e.lopez@nyu.edu" already exists
    And I am on the registration page
    When I fill in "Email" with "E.LOPEZ@nyu.edu"
    And I fill in "Password" with "password123"
    And I press "Create Account"
    Then I should see the error message "An account with this email already exists"

# User Story 2: Google and GitHub Registration
#Happy Path
Scenario: User successfully creates an account using Google authentication
    Given I am not a signed-in user
    And I am on the registration page
    When I press "Sign up with Google"
    And I successfully authenticate and authorize access with Google
    Then a new account should be created
    And I should see the message "Account registered successfully with Google"

# Sad Path
Scenario: User cancels GitHub authentication during registration
    Given I am not a signed-in user
    And I am on the registration page
    When I press "Sign up with GitHub"
    And I cancel authorization with GitHub
    Then I should be redirected back to the registration page
    And I should see the message "Account registration with GitHub failed"

# Edge Case
Scenario: User signs into an existing account using a previously linked Google or GitHub account
    Given I am not a signed-in user
    And an account linked to GitHub already exists
    And I am on the registration page
    When I press "Sign up with GitHub"
    And I successfully authenticate with the linked GitHub account
    Then I should be signed into my existing account
    And a duplicate account should not be created

Scenario: User registration is rejected when the OAuth provider identity does not match
    Given I am not a signed-in user
    And I am on the registration page
    When I press "Sign up with Google"
    And the OAuth authentication response identifies a different provider
    Then I should be redirected back to the registration page
    And I should see the error message "Account registration with Google failed"
    And no new user account should be created
    And I should remain unauthenticated


# Security: Email ownership verification
Scenario Outline: User registration is rejected without verified OAuth email ownership
    Given I am not a signed-in user
    And I am on the registration page
    When I press "Sign up with <provider>"
    And the <provider> authentication response contains an unverified email address
    Then I should be redirected back to the registration page
    And I should see the error message "Account registration with <provider> failed"
    And no new user account should be created
    And I should remain unauthenticated
    Examples:
        | provider |
        | Google   |
        | GitHub   |

# User Story 3: Registration Form Validation
# Happy Path
Scenario: User submits a registration form with all required fields completed correctly
    Given I am not a signed-in user
    And I am on the registration page
    When I fill in "Email" with "e.lopez@nyu.edu"
    And I fill in "Password" with "password123"
    And I press "Create Account"
    Then I should see the message "Account was successfully created"
    And I should not see any validation errors

# Sad Path
Scenario: User fails to create an account without a password
    Given I am not a signed-in user
    And I am on the registration page
    When I fill in "Email" with "e.lopez@nyu.edu"
    And I leave "Password" blank
    And I press "Create Account"
    Then I should see the error message "Password can't be blank"

# Edge Case
Scenario: User's valid form information is preserved after submitting invalid fields
    Given I am not a signed-in user
    And I am on the registration page
    When I fill in "Email" with "e.lopez@nyu.edu"
    And I fill in "Password" with "1"
    And I press "Create Account"
    Then I should see an error message indicating that the password is too short
    And the "Email" field should still contain "e.lopez@nyu.edu"