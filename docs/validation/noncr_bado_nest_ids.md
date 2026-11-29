# Non-Cass BADO nest IDs after tally 99

For a new positive non-Cass BADO nest ID, use `BA`, the two-digit GPS ID,
and the running tally. Tallies `01`–`99` use two digits; tallies `100`–`999`
use three. Thus GPS 33, tally 112 is `BA33112`, while GPS 33, tally 12 is
`BA3312`. These are different nest IDs. GPS 3, tally 112 is `BA03112`,
not `BA3112`: the latter can be read as GPS 31, tally 12. Retain the full
tally when entering NESTS, CAPTURES, EGGS, or RESIGHTINGS; do not remove a
zero from the GPS ID or let the application truncate the value. Cass River
plot prefixes and negative brood IDs retain their existing formats.
`-BA33112` exceeds the current seven-character CAPTURES column and is not
supported by this patch.

The [guarded Adminer patch](../../DATABASE/extend_noncr_bado_nest_tallies_2026-11-29.SQL)
updates only the four currently installed hard/combined inspector definitions
for NESTS, CAPTURES, EGGS, and RESIGHTINGS. Its source hashes and row comments are
pinned to the 29 November 2026 inspector metadata export. Merging this file
does not install it in the field database. Run it manually only after a fresh
backup, with **Stop on error** enabled, and require `PATCHED_4_VERIFIED` plus
four receipt rows. If any source guard fails, inspect the current definitions
and prepare a new patch; never replace Mihai's newer RESIGHTINGS code with an
older archived export. The editable R exports document the revised rule, while
the dated archive remains unchanged.

For rollback, compare the four installed inspector hashes with the patch's
postflight receipt, then restore only those four definitions from the private
pre-install backup. Review any intervening inspector edits first. Reverting
the repository source alone does not change installed database inspectors.

An existing `BA3` plus three-digit tally workaround may resemble a two-digit
GPS code plus two-digit tally. Review such IDs with their related nest, egg,
capture, and resighting records before any manual correction. No automatic
renaming or data migration is part of this patch.

The GPS manager's selector choices come from `gpxui/global.R`, not
`OBSERVERS.gps_id`. Selecting a GPS ID shows waypoint records only when that ID
has `GPS_POINTS` rows. `GPS_TRACKS` rows alone do not establish a waypoint.
The current external [`gpxui` waypoint reader](https://github.com/ornitho-logics/gpxui/blob/main/R/gpx_read.R)
uses `read_all_waypoints(..., int_names_only = TRUE)`: it converts waypoint
names to integers and drops names that cannot be converted. A waypoint named
`TEST` is therefore excluded by that code, even if the upload otherwise succeeds.
This explanation assumes the deployed package uses the same reader. Check the
actual point count below, then save a new waypoint with a numeric name on GPS
33 and upload its GPX folder. Ensure its `DEVICE_ID.txt` identifies device 33.
After a manual deployment, use this read-only Adminer check to distinguish
selector visibility from waypoint import:

```sql
SELECT 'GPS_POINTS' AS source_table, COUNT(*) AS rows_found
FROM FIELD_2026_BADOatNZ.GPS_POINTS WHERE gps_id = 33
UNION ALL
SELECT 'GPS_TRACKS', COUNT(*)
FROM FIELD_2026_BADOatNZ.GPS_TRACKS WHERE gps_id = 33;
```

If the point count is zero, inspect the GPX export and upload process for an
actual numeric-named waypoint record. On the Explore map, select GPS 33 and
choose a start date before that waypoint's timestamp. Do not create a
substitute point from an unverified track position or free-text comment.
