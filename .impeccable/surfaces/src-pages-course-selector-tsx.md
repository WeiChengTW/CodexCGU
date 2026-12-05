---
version: 1
slug: "src-pages-course-selector-tsx"
primary_target: "src/pages/course-selector.tsx"
related_targets: []
---

## Direction contract

THESIS: Make course planning feel like reading one reliable index. The page refuses the category-default split between a dense result table and a disconnected timetable by keeping each course, its time slot, and its conflict state linked.

OWN-WORLD: The page uses CGU poster orange `#FFA31A`, deep purple `#5B2A86`, cream `#FFF8EC`, warm ink `#2E241B`, and red conflict `#D9504B`. White data panels, fine warm borders, compact labels, and deliberate tabular spacing carry the identity. The signature move is linked selection: selecting a course highlights its row and its timetable block together.

STORY: The student understands the current term and the available course set, adds a candidate to a tentative plan, sees the resulting credit total, and learns immediately whether a time conflict was introduced.

FIRST VIEWPORT: A 1440px desktop view opens with a 72px orange header containing the CGU Course Selector mark and term selector. The main area uses a wide left course index and a narrower right planning workspace. Search and filters sit above the course table. The right workspace leads with the weekly timetable, then planned-course rows and credit summary. The primary action is the row-level `加入規劃` button.

FORM: The chosen direction is 橘紫課程索引, position 4 in the direction roll, seed: a49f5f0544ead126. The visual world borrows transit-map discipline only for linked course and timetable focus states, while navigation and controls remain standard web components.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
