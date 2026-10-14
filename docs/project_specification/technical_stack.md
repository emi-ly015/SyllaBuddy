# 3.0 Technical Stack Component Listing, Description, and Rationale
**File: [`docs/project_specification/technical_stack.md`]**

| Component | Technology | Rationale |
|---|---|---|
| Language | Ruby 3.x | Ruby lets a small team build web features quickly. Its syntax reads close to plain English, which makes code easier to review and helps teammates with different experience levels get started. Ruby also has RubyGems, a large collection of ready-made packages ("gems") for things we need, such as Devise for user accounts and Google's Calendar gem for calendar sync. Using existing gems saves us from writing these from scratch. |
| Web Framework | Ruby on Rails 8.1 (API mode) | Rails has built-in tools for REST-style routes, database migrations and background jobs. It follows "convention over configuration," meaning it uses standard folder layouts, naming rules, and default settings, so we spend less time on setup and more time building features. It also follows the DRY ("Don't Repeat Yourself") principle, where shared logic is written once and reused, which makes the code easier to maintain as the app grows. Rails' generators also match our planned models (users, courses, events, friends), and well-known sites such as GitHub and Shopify are built on it. |
| Database | PostgreSQL, hosted on Supabase | PostgreSQL is a relational database, which fits our data because users, courses, events, and friendships are connected to each other (for example, a friendship links two users, and an event belongs to a user and a course). It uses foreign keys to enforce these links, so an event can't point to a user who no longer exists. Rails supports PostgreSQL through its built-in database layer (Active Record), so we can read and write data using Ruby code instead of writing raw database commands, and we track every change to the database structure in versioned migration files that the whole team can apply the same way. Supabase hosts the PostgreSQL database for us, so we don't have to install, back up, or run our own database server. |
| Cache & Queue Store | Solid Cache and Solid Queue (made default in Ruby on Rails 8) | Our app needs background jobs for sending event reminders and weekly summaries, and for calling the Gemini API without making the user wait. Solid Queue runs these jobs, including on a schedule, and Solid Cache stores frequently requested data so it loads faster. Both come with Rails 8 and use our existing PostgreSQL database, so we don't need to set up and pay for a separate server. |
| Authentication | ??? | ??? |
| Testing Framework | ??? | ??? |
| API Documentation | ??? | ??? |
| External API | ??? | ??? |
| Deployment / Hosting | ??? | ??? |

---