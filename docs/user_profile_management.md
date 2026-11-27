<!--- User Profile Management --->
<!--- Charlotte Shi --->

# Feature: User Profile Management

## User Story 1: Update Academic Information

As a student, 
I want to update my school, major, and academic year,
so that my profile reflects my current academic information.

### Acceptance criteria
1. Happy Path: When I submit valid academic information, the updated information is saved.
2. Happy Path: After saving, I see a confirmation message and my updated profile.
3. Happy Path: When I open the edit form, it displays my currently saved academic information.
4. Sad Path: If I leave the required school field blank, I see an error message and the changes are not saved.
5. Edge Case: If I leave the optional academic year field blank, I can still save my profile.


## User Story 2: Update Display Name and Profile Picture

As a student,
I want to update my display name and profile picture,
so that other students can recognize me on the platform.

### Acceptance criteria
1. Happy Path: When I save a non-blank display name, it appears on my profile.
2. Happy Path: When I upload a valid JPG or PNG image, it appears as my profile picture.
3. Sad Path: If my display name is blank or contains only spaces, I see an error and my previous name is preserved.
4. Sad Path: If I upload an unsupported file type, I see an error message and my previous profile picture is preserved.
5. Edge Case: If I have not uploaded a profile picture, my profile displays a default avatar.


## User 3: Control Mutual Friends Visibility

As a student, 
I want to control whether mutual friends are displayed on my profile,
so that I can manage the information other users see.

### Acceptance Criteria
1. Happy Path: My profile settings include an option to show or hide mutual friends.
2. Happy Path: When visibility is enabled, another user viewing my profile sees only friends we have in common.
3. Happy Path: When visibility is disabled, visitors do not see the mutual friends list.
4. Sad Path: If another user attempts to change my mutual friends visibility setting, the system denies the request and my existing preference is preserved.
5. Edge Case: When visibility is enabled but we have no mutual friends, the profile displays "No mutual friends."

# MVC Components

## Model
- Extend the existing User model with school, major, academic_year, display_name, and show_mutual_friends attributes.
- Validate the presence of school and display_name when updating the user profile.
- Allow academic_year to be optional.
- Use Active Storage to attach one profile picture to each user.
- Validate uploaded profile pictures to accept only JPG and PNG images.
- Use the existing friends table to determine mutual friends between users based on accepted friend connections.
- Store the mutual friends visibility preference as a boolean attribute.

## View
- A profile/edit.html.erb view with a form for updating academic information, display name, profile picture, and mutual friends visibility settings.
- A profiles/show.html.erb view to display the user's academic information, display name, profile picture.
- Display a defalut avatar if the user has not uploaded a profile picture.
- Display mutual friends based on the user's visibility preference.
- Display "No mutual friends" when visibility is enabled and there are no mutual friends.
- Display confirmation messages after successful profile updates and validation error messages when updates fail.

## Controller
- A ProfilesController with show, edit, and update actions to display, edit, and update user profiles.
- Require authentication for profile management. 
- Ensure that users can only edit and update their own profiles.
- Use strong parameters to restrict profile updates to permitted attributes.
- Redirect users to their profile page with a confirmation message after successful updates.
- Render the edit form with validation error messages when updates fail.