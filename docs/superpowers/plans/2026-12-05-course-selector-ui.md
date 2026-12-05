# CGU Course Selector UI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first runnable React + Vite course-planning screen for course search, tentative enrollment, weekly schedule, and conflict feedback.

**Architecture:** Use a small Vite React app with typed fixture data and pure scheduling helpers. Keep course data and conflict calculation separate from UI state so the later shared API can replace the fixture client without redesigning the screen.

**Tech Stack:** React, TypeScript, Vite, Node.js test runner, CSS, and Playwright MCP.

---

### Task 1: App scaffold and fixture contract

**Files:**
- Create: `package.json`, `index.html`, `src/main.tsx`, `src/types.ts`, `src/data/courses.ts`
- Create: `vite.config.ts`, `tsconfig.json`

- [x] Create a Vite React TypeScript app with `dev`, `build`, and `test` scripts.
- [x] Define `Course`, `TimeSlot`, and `CourseCategory` types.
- [x] Add local fixture courses from the approved design direction.
- [x] Verify `npm run build` succeeds.

### Task 2: Conflict calculation

**Files:**
- Create: `src/lib/schedule.ts`
- Test: `src/lib/schedule.test.ts`

- [x] Write a failing test for overlapping periods on the same weekday.
- [x] Write a failing test proving different weekdays do not conflict.
- [x] Implement `getConflicts(courses)` and `getCourseConflicts(course, selectedCourses)`.
- [x] Run `npm test -- --run` and verify all tests pass.

### Task 3: Course selector screen

**Files:**
- Create: `src/pages/course-selector.tsx`, `src/App.css`, `src/components/PlanningPanel.tsx`, `src/components/PlanningPanel.css`

- [x] Render the orange header, demo term label, search input, filters, course table, planning list, timetable, and credit summary.
- [x] Implement keyword filtering across code, name, and instructor.
- [x] Implement add/remove planning actions with conflict feedback.
- [x] Keep the linked-selection signature by highlighting the selected course row and timetable block.
- [x] Add responsive layout for narrow screens.

### Task 4: Verify and document handoff

**Files:**
- Modify: `HANDOFF.md`, `README.md`

- [x] Start Vite and verify the main flow with Playwright MCP.
- [x] Run `npm run build` and `npm test -- --run`.
- [x] Update handoff with the new commands, implemented behavior, and remaining API/SQL work.
