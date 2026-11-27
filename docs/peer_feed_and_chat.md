<!--- Peer Feed & Chat --->
<!--- Charlotte Shi --->

# Feature: Peer Feed & Chat

## User Story 1: Create Posts

As a student,
I want to share experiences, resources, and questions,
so that I can exchange useful information with my friends.

### Acceptance Criteria
1. Happy Path: When I submit a valid post, the post is successfully published and visible to students according to its visibility settings.
2. Sad Path: When I submit an empty post, the system displays an error message and does not publish the post.
3. Edge Case: I can report a post that violates community guidelines, and the system confirms that the report has been submitted.


## User Story 2: View Personalized Feed

As a student,
I want to view posts shared by my friends and recommended posts,
so that I can stay updated and discover useful information.

### Acceptance Criteria
1. Happy Path: When I visit my feed, the system displays posts published by my friends.
2. Sad Path: The system does not display private posts published by users who are not my friends.
3. Edge Case: If my friends have not published any posts, the system displays recommended public posts instead.


## User Story 3: Private Messaging

As a student,
I want to send private messages to other students,
so that I can communicate with them directly.

### Acceptance Criteria
1. Happy Path: When I send a valid private message, the message appears in the conversation and is visible to the recipient.
2. Sad Path: When I attempt to send an empty message, the system displays an error message and does not send the message.
3. Edge Case: When a free user reaches the AI suggested message limit, the system prevents further AI suggestions but still allows the user to send messages manually.

# MVC Design Outline

## Models
- User: Represents a student and stores subscription information.
- Friend: Reuses the existing friend relationship model.
- Post: Stores the author, content, visibility, and publication timestamp.
- Message: Stores the sender, recipient, content, and message timestamp.
- Report: Records reported content, the reporter, and the report reason.
- AIUsage: Tracks AI suggested message usage and subscription limits.

## Views
- Create Post Page: Allows students to create and publish posts.
- Personalized Feed Page: Displays friends' posts and recommended public posts.
- Report Form: Allows students to report inappropriate content.
- Chat Page: Displays private conversations and allows students to send messages and request AI suggestions.

## Controllers
- PostsController:
    - Handles post creation.
    - Validates post content.
    - Manages post visibility.

- FeedController:
    - Retrieves posts published by friends.
    - Retrieves recommended public posts.
    - Filters out unauthorized private posts.

- ReportsController:
    - Handles content violation reports.
    - Confirms successful report submission.

- MessagesController:
    - Retrieves private conversations.
    - Handles message creation.
    - Prevents empty messages from being sent.
    - Prevents unauthorized access to private conversations.

- AISuggestionsController:
    - Handles AI suggested message requests.
    - Checks subscription status and usage limits.
    - Prevents further AI suggestions when the limit is reached.