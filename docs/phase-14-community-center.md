# Phase 14 — Community Center and Cockroach Monster

## Delivered

- Added the walkable community-center block between the school and central shelter, with continuous ground, road markings, sidewalks, boundaries, a civic hall, and stationery warehouse.
- Added warehouse clerk 周先生 and a quotient-invariant task about equal-sized pencil-refill boxes. The NPC has an E-interaction collision shape and a map marker.
- Added two safe rooms with save devices and eight hiding places.
- Added an otherworld lesson with count changes, hints, and a retryable practice question.
- The cockroach monster stays dormant until the escape lesson starts.
- Connected the school and community-center roads in both directions.

## Verification

- `tests/community_center_phase_smoke.gd`
- `tests/civic_zone_transition_smoke.gd`
- Existing school and region round-trip regression tests
