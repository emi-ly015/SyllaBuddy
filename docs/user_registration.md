# Feature: User Registration

## User Story 1
As a student, I want to create an account using my email and password so that I can save my preferences and access personalized features.

## Acceptance Criteria
1. Happy Path: If the user enters a valid email address, a password that meets the minimum security requirements, then the system creates an account and confirms successful registration.
2. Sad Path: If a user enters an email address already associated with an existing account, when they submit the registration form, the system displays an error message and allows them to enter a different email address without creating a duplicate account.
3. Edge Case: If a user enters an email address containing uppercase letters that matches an existing account's email address, when they submit the registration form, the system recognizes the email addresses as equivalent and prevents duplicate registration.

## User Story 2
As a student, I want to create an account using my GitHub or Google account so that I can access the system without managing a separate password.

## Acceptance Criteria
1. Happy Path: A user clicks on Google or GitHub registration, when they successfully authenticate with the provider and authorize the required permissions, the system creates an account.
2. Sad Path: If a user cancels the authorization process or the OAuth provider rejects authentication, they are redirected back to the application and an appropriate error message is displayed.
3. Edge Case: If a student selects Google or GitHub registration using an account already linked to an existing account, if authentication succeeds, the system signs them into their existing account instead of creating a duplicate.

## User Story 3
As a new user, I want clear validation and error messages on registration fields so that I can fix mistakes quickly without losing my form data

## Acceptance Criteria
1. Happy Path: If a user completes all required registration fields with valid information, when they submit the form, the system accepts the information without displaying any errors.
2. Sad Path: If a user leaves a required field blank, the system prevents registration when the form is submitted and displays a specific error message identifying the invalid field.
3. Edge Case: If a user submits a form containing both valid and invalid fields, when the system displays validation errors, the previously entered non-sensitive information remains populated so the user can correct only the invalid fields.

# MVC Components

## Model
* The user model has first_name, last_name, email, role, created_at, and last_sign_in_at attributes.
* The user model validates required fields, email uniqueness, and password requirements.

## View
* A registrations/new.html.erb view with a registration form for email/password signup, Google/GitHub OAuth options, and validation error messages.

## Controller
* RegistrationsController with new and create actions to display the registration form and process new user registrations.
* OmniauthCallbacksController to handle Google and GitHub OAuth authentication responses.