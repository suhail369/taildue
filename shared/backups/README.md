# TailDue backups

This folder describes the backup format and holds samples of it. The iPhone tests read them now and the Android tests will read the same files, so an owner can move between phones with one file.

## The two shapes

| | Name | Holds |
|---|---|---|
| Copy of one day, in the folder the owner picked | `2026-12-28 TailDue.json` | The records. Photos lie next to it in `TailDue photos`, each one once. |
| One file with everything | `TailDue 2026-12-28.zip` | `TailDue.json`, plus the photos in `photos/` |

- A second file of the same day is called `2026-12-28 TailDue (2).json`. The app only writes over the file it wrote itself.
- Files older than the newest 30 days that have one are removed.
- Photos are JPEG files named after their ID in capitals, such as `7A1D….jpg`.
- The zip is stored without compression, because photos do not get smaller. Names are UTF-8.

## The records, version 1

| Field | Meaning |
|---|---|
| `format` | Always `TailDue backup` |
| `version` | `1`. An app that meets a higher number says so and changes nothing. |
| `made` | When the copy was made |
| `pets` | At least one. Each pet holds its `items`, and each item its `doses`. |
| `pets.animal` | `dog`, `cat`, `rabbit`, `hamster`, `bird`, `fish`, `turtle`, `mouse`, `lizard`, `snake`, `horse`, `cow`, `goat`, `sheep`, `pig`, `chicken`, `duck` or `other` |
| `pets.colour` | `sky`, `lilac`, `rose`, `sand`, `slate`, or the owner's own such as `#1E90FF` |
| `pets.photo` | ID of the photo, if there is one |
| `pets.archived` | The day the pet was archived, if it was |
| `items.kind` | `vaccine`, `deworming` or `tickAndFlea` |
| `items.name` | As on the sticker. Empty for deworming and tick and flea. |
| `items.firstDue` | For an item without a dose: when the vet wants to see the pet |
| `doses.nextDue` | As the vet wrote it. Left out when there is no next date. |
| `added`, `recorded`, `made` | Moments, in whole milliseconds since 1970 |

Days are written as `2027-12-28` and have no time zone. A field without a value is left out.

A file is damaged when it cannot be read as above, when it holds no pet, or when an ID appears twice. A damaged file is never restored in part.

**Changing the format:** a new field must be optional, so older files stay readable. Raise `version` only when an older app would misunderstand the file, and add a sample here each time.

## Samples

- `version-1.json` and `version-1.zip`: two pets with everything that version 1 can hold. The zip also has the photo.
- `newer-version.json`: from a version that does not exist yet.
- `names.json`: which file names belong to the app, and which ones are removed.
