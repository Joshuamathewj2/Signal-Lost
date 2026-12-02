# Requests: index and decisions (owner T1)

Lanes file one request per file in `docs/COORD/requests/<lane>-<NNN>-<slug>.md`. T1 records each decision here.

| Id | Lane | Subject | Decision | Date |
|---|---|---|---|---|
| agy-trial | agy | Independent review of T1 core (`agy/review/T1_core_review.md`) | **Trial passed.** 27 findings, 15 verified live, file:line evidence, stayed in its lane. 24 fixed by T1 (tests: `tests/live/test_zodiac_core_fixes.tscn`); #17 fixed via `Zodiac.dash_mult()`; perf #25–27 partly (backdrop scanlines, Thermal consts, Guardian scan, idle redraws). agy task 1 (`tools/agy/sprite_post/`) **unlocked**. | 2026-12-02 |
