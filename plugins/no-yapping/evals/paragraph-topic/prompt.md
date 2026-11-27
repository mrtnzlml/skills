---
max_turns: 4
allowed_tools: [Skill]
---

Write a short update for the team channel from these notes. Output the update
only.

- The orders database migration finished on Tuesday; reads moved to the new
  cluster, and writes move on Thursday after the load test passes.
- From next week, on-call shifts change from 12 hours to 24 hours, and the
  handover moves to 10:00.
- The old orders cluster stays read-only for two weeks, then we delete it.
- Anyone who cannot cover a 24-hour shift should tell Dana by Friday.
