@wip @google_calendar_sync
Feature: Google Calendar Sync
    As a signed-in user,
    I want my confirmed events from my uploaded syllabi and timetable to be synced to Google Calendar
    So that I can synchronize my academic schedule between both platforms

# User Story 1: Sync confirmed syllabus events to Google Calendar
# Happy Path
Scenario: User syncs a confirmed event to Google Calendar
    Given I am a signed-in user
    And I have connected my Google Calendar account to SyllaBuddy
    And I have a confirmed event 'Software Engineering Exam' extracted from an uploaded syllabus, scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    When I open the event
    And I click the 'Sync with Google Calendar' button
    Then the event 'Software Engineering Exam' should be added to my Google Calendar
    And the synchronized event should have the date '2026-12-21', time '10:30 AM', and location '2 MTC'

# Sad Path
Scenario: User attempts to sync an event without connecting Google Calendar
    Given I am a signed-in user
    And I have not connected my Google Calendar account to SyllaBuddy
    And I have a confirmed event 'Software Engineering Exam' extracted from an uploaded syllabus, scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    When I open the event
    And I click the 'Sync with Google Calendar' button
    Then I should see the message 'A Google Calendar account has not been connected. Would you like to connect your account?'
    And the event should not be synchronized to Google Calendar

# Edge Case
Scenario: User attempts to sync an event that is already synchronized
    Given I am a signed-in user
    And I have connected my Google Calendar account to SyllaBuddy
    And I have a confirmed event 'Software Engineering Exam' extracted from an uploaded syllabus, scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    And the event has already been synchronized with Google Calendar
    When I open the event
    And I click the 'Sync with Google Calendar' button
    Then I should see the message 'This event has already been synced to Google Calendar.'
    And no duplicate event should be created in Google Calendar

# User Story 2: Reflect Google Calendar changes in SyllaBuddy
# Happy Path
Scenario: User changes the time of a synchronized event in Google Calendar
    Given I am a signed-in user
    And I have connected my Google Calendar account to SyllaBuddy
    And I have an event 'Software Engineering Exam' scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    And the event has already been synchronized with Google Calendar
    When I change the event time in Google Calendar to '11:30 AM'
    And I save the changes in Google Calendar
    And the Google Calendar changes are synchronized with SyllaBuddy
    And I visit the SyllaBuddy timetable page
    Then I should see the event 'Software Engineering Exam' scheduled for '2026-12-21' at '11:30 AM' in '2 MTC'

# Sad Path
Scenario: User edits a Google Calendar event without saving the changes
    Given I am a signed-in user
    And I have connected my Google Calendar account to SyllaBuddy
    And I have an event 'Software Engineering Exam' scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    And the event has already been synchronized with Google Calendar
    When I change the event time in Google Calendar to '11:30 AM'
    But I do not save the changes
    And the Google Calendar changes are synchronized with SyllaBuddy
    And I visit the SyllaBuddy timetable page
    Then I should still see the event 'Software Engineering Exam' scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'

# Edge Case
Scenario: User saves an event in Google Calendar without changing its details
    Given I am a signed-in user
    And I have connected my Google Calendar account to SyllaBuddy
    And I have an event 'Software Engineering Exam' scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    And the event has already been synchronized with Google Calendar
    When I save the event in Google Calendar without changing its details
    And the Google Calendar changes are synchronized with SyllaBuddy
    And I visit the SyllaBuddy timetable page
    Then I should still see the event 'Software Engineering Exam' scheduled for '2026-12-21' at '10:30 AM' in '2 MTC'
    And no duplicate event should be created in SyllaBuddy

# User Story 3: Connect Google Calendar
# Happy Path
Scenario: User successfully connects their Google Calendar account
    Given I am a signed-in user
    And I have not connected my Google Calendar account to SyllaBuddy
    When I visit the Google Calendar connection page
    And I click the 'Connect Google Calendar' button
    Then I should be redirected to the Google authorization page
    When I grant SyllaBuddy permission to access my Google Calendar
    Then I should be redirected back to SyllaBuddy
    And my Google Calendar account should be successfully connected to SyllaBuddy
    And I should see 'Google Calendar connected successfully.'

# Sad Path
Scenario: User denies permission to access their Google Calendar
    Given I am a signed-in user
    And I have not connected my Google Calendar account to SyllaBuddy
    When I visit the Google Calendar connection page
    And I click the 'Connect Google Calendar' button
    Then I should be redirected to the Google authorization page
    When I deny SyllaBuddy permission to access my Google Calendar
    Then I should be redirected back to SyllaBuddy
    And I should see the message 'Permission to access Google Calendar was denied.'
    And my Google Calendar account should remain disconnected

# Edge Case
Scenario: User attempts to connect an already connected Google Calendar account
    Given I am a signed-in user
    And I have already connected my Google Calendar account to SyllaBuddy
    When I visit the Google Calendar connection page
    And I click the 'Connect Google Calendar' button
    Then I should see the message 'Your Google Calendar account is already connected.'
    And no duplicate Google Calendar connection should be created
