# Feature: Notifications

## User Story 1
As a student, I want to receive notifications about upcoming events 24 hours before they occur so that I can be reminded about events I may have forgotten about.

## Acceptance Criteria
1. Happy Path: If a student has enabled notifications for an upcoming event, the system sends an email to their registered email address 24 hours before the event, including the event name, date, time, and location.
2. Sad Path: If a student has disabled notifications for an event, the system does not send an email reminder 24 hours before the event.
3. Edge Case: If an event is canceled before its scheduled notification time, the system does not send the reminder email.

## User Story 2
As a Pro tier student, I want to receive a summarized version of the events in my upcoming week's schedule so that I can plan ahead.

## Acceptance Criteria
1. Happy Path: If a Pro tier student has upcoming scheduled events, deadlines, or classes, the system sends a weekly email summary to their registered email address containing the event names, dates, and times.
2. Sad Path: If a Free tier student attempts to enable weekly schedule summaries, the system prevents them from enabling the feature and displays a message indicating that a Pro subscription is required.
3. Edge Case: If a Pro tier student has no upcoming events, deadlines, or classes for the following week, the system does not generate or send a weekly schedule summary.

## User Story 3
As a student, I want to receive email notifications when someone sends me a private message so that I can read and respond to messages in a timely manner.

## Acceptance Criteria
1. Happy Path: If a student receives a new private message, the system sends an email notification to their registered email address containing the sender's name and a link to view the message.
2. Sad Path: If a student has disabled email notifications for private messages, the system does not send an email when a new message arrives, but the message remains accessible within the application.
3. Edge Case: If a student receives an email notification about a private message that the sender deletes, clicking the notification link displays a message indicating that this message has been deleted.

# MVC Components

## Model
* The Notification model with user_id, notification_type, status, and sent_at attributes
* An Event model with event_name, event_time,
  notifications_enabled, and status attributes.
* A User model with email, subscription_tier, and notification
  preference attributes.

## View
* A notifications/settings.html.erb view with options to enable or disable email notifications and weekly schedule summaries (Pro).
* A notifications/show.html.erb view to display notification details or indicate when a linked message is no longer available.

## Controller
* A NotificationsController with index, show, and update actions to display notifications and manage notification preferences.