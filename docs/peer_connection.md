<!--- Peer Connection --->
<!--- Charlotte Shi   --->

# Feature: Peer Connection

## User Story 1: Find Peers by Course

As a student,
I want to find peers who are taking or have taken the same course,
so that I can find study partners and connect with experienced students.

### Acceptance Criteria
1. Happy Path: When I search by a valid course, the system displays students who are currently taking or have previously taken that course.
2. Sad Path: When I search for a nonexistent course, the system displays a "Course not found" message and provides a link to create a new course.
3. Edge Case: If no other students have taken the selected course, the system displays an empty result message. 

## User Story 2: View Profile Visitor History

As a student, 
I want to view the visitor history of my profile,
so that I can discover students who are interested in connecting with me.

### Acceptance Criteria
1. Happy Path: When another student visits my profile, their visit appears in my visitor history.
2. Sad Path: If another student attempts to access my visitor history, the system denies the request.
3. Edge Case: If no students have visited my profile, the system displays an empty visitor history message.


## User Story 3: Initiate Networking

As a student,
I want to initiate connections with peers discovered through course searches,
so that I can expand my academic network.

### Acceptance Criteria
1. Happy Path: I can access a peer's profile and initiate a connection from the course search results.
2. Sad Path: The system excludes my own profile from the course search results.
3. Edge Case: If a peer is already my friend, the system displays the existing connection status instead of offering a new connection request.

# MVC Design Outline

## Models
- User: Represents a student and their profile information.
- Course: Stores course information, including course name and course code.
- Enrollment: Associates users with courses and records current or past enrollment.
- ProfileVisit: Records profile visitors, profile owners, and visit timestamps.
- Friend: Reuses the existing friend relationship model to determine connection status.

## Views
- Peer Search Page: Allows students to search for peers by course.
- Search Results Page: Displays matching students, their profile links, and connection statuses. Provides a link to create a new course if the searched course does not exist.
- Profile Visitor History Page: Displays students who have visited the current user's profile.
- User Profile Page: Allows students to initiate connections through the existing friend request features.

## Controllers
- PeerConnectionsController:
    - Headles course searches.
    - Retrieves matching students.
    - Excludes the current user from search results.
    - Displays connection statuses.
    - Handles nonexistent courses by providing a link to create a new course.

- ProfileVisitisController:
    - Retrieves the current user's visitor history.
    - Prevents unauthorized access to visitor history.

- ProfilesController:
    - Records profile visits when another student views a profile.

- FriendsController:
    - Reuses existing friend request functionality.