# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

delegated: use React + Vite for the first web implementation. The interface is an interactive course-planning tool with shared API data and does not need SSR in the first version.

## Users

Chang Gung University students who are planning courses for an upcoming term. They arrive while comparing course sections and need to make a workable schedule quickly.

## Product Purpose

CGU Course Selector helps a student search course offerings, filter the catalog, build a tentative enrollment list, and detect schedule conflicts before using the official school system. Success means the student can understand the current term, assemble a conflict-free plan, and see the resulting credit summary without copying course data between pages.

## Positioning

The web app is the planning surface and the companion users can keep open while selecting courses. A separate userscript shows graduation-credit progress inside the school system. Both surfaces use one backend API and database so course, enrollment, and graduation-rule results stay consistent.

## Operating Context

- The user signs in with the Chang Gung school system identity.
- The first version focuses on planning and conflict checks. It does not submit enrollment to the school system.
- Course and enrollment data is synchronized from school-system sources and carries a last-updated status.
- Graduation rules will be supplied later as SQL and evaluated on the backend.
- The poster at `poster.jpeg` is the visual reference for the existing project identity.

## Capabilities and Constraints

- Course search by course name, course code, and instructor.
- Filters for department, year, course category, credits, weekday, and period.
- Tentative enrollment list with add and remove actions.
- Weekly timetable with conflict details.
- Credit summary for planned courses and graduation progress returned by the API.
- Shared API contract for the web app and userscript.
- Desktop-first layout that remains usable on narrow screens.
- SQL rules are not available yet and must stay in the backend data/rules layer.

## Brand Commitments

- Product name and project context use CGU Course Selector.
- Preserve the poster's orange, purple, cream, and information-dense campus-tool character.
- Use the poster as a reference for palette and density, not as a literal page layout.

## Evidence on Hand

- `poster.jpeg` contains the original CGU Codex Hackathon poster and a course-selector concept with course rows, a weekly timetable, conflict indicators, and credit progress.
- `docs/superpowers/specs/2026-12-05-cgu-course-selector-design.md` records the approved initial product and API direction.
- Public reference repositories are `WeiChengTW/CGU-Course-Selector-Web` and `WeiChengTW/Graduation-Credit-Calculator`.
- No production course database, SQL rules, or backend implementation is present in this workspace yet.

## Product Principles

- Make course comparison and conflict detection possible in one continuous workflow.
- Show states and data freshness clearly so planning decisions have visible evidence.
- Keep graduation logic in the shared backend so the web app and userscript cannot drift.
- Prefer dense, scannable information over decorative content.
- Treat the official school system as the source of identity and final enrollment authority.

## Accessibility & Inclusion

- The first web surface targets keyboard and pointer use on desktop and remains usable on narrow screens.
- WCAG AA contrast is required for body text and status states.
- Conflict, error, and sync states must use text and icons in addition to color.
- Course tables, filters, dialogs, and feedback states need accessible names and keyboard focus.
