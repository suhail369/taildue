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

## The records

| Field | Meaning |
|---|---|
| `format` | Always `TailDue backup` |
| `version` | `4` when there are weights, otherwise `3` when there are vets, vet names on doses or booked visits, otherwise `2` when there are booklet photos, otherwise `1`. An app that meets a higher number than it knows says so and changes nothing. |
| `made` | When the copy was made |
| `pets` | At least one. Each pet holds its `items`, and each item its `doses`. |
| `pets.animal` | `dog`, `cat`, `rabbit`, `hamster`, `bird`, `fish`, `turtle`, `mouse`, `lizard`, `snake`, `horse`, `cow`, `goat`, `sheep`, `pig`, `chicken`, `duck` or `other` |
| `pets.colour` | `sky`, `lilac`, `rose`, `sand`, `slate`, or the owner's own such as `#1E90FF` |
| `pets.photo` | ID of the photo, if there is one |
| `pets.archived` | The day the pet was archived, if it was |
| `pets.booklet` | From version 2: photos of booklet pages and stickers, oldest first. Left out when there are none. |
| `booklet.id` | ID of the photo |
| `booklet.done` | `true` when the owner says that everything on it was typed in |
| `pets.weights` | From version 4: every weight, oldest first. Left out when there are none. |
| `weights.day` | The day the pet was weighed |
| `weights.grams` | Whole grams, from 1 to 9,999,999, also when the owner types pounds |
| `pets.vets` | From version 3: IDs of the vets that see this pet |
| `pets.usualVet` | From version 3: which of them is called to book |
| `items.kind` | `vaccine`, `deworming` or `tickAndFlea` |
| `items.name` | As on the sticker. Empty for deworming and tick and flea. |
| `items.firstDue` | For an item without a dose: when the vet wants to see the pet |
| `items.visit` | From version 3: what was arranged. It counts only while `after` is the newest dose of the item. |
| `visit.after` | ID of the newest dose when it was arranged. Left out when there was none. |
| `visit.booked` | The day of the visit |
| `visit.remind` | No reminder before this day |
| `doses.nextDue` | As the vet wrote it. Left out when there is no next date. |
| `doses.photo` | From version 2: ID of the photo in the same pet's `booklet` that shows this dose, if there is one |
| `doses.vet` | From version 3: the name of who gave it, as text. It stays when the vet is removed. |
| `vets` | From version 3: `name`, `clinic`, `phones`, `addresses`, `email`, `note`. The first number and the first address are the main ones. |
| `phones.mobile` | `true` for a number that can receive messages |
| `vets.copied` | The day it was copied from the phone's contacts |
| `added`, `recorded`, `made` | Moments, in whole milliseconds since 1970 |

Days are written as `2027-12-28` and have no time zone. A field without a value is left out.

A file is damaged when it cannot be read as above, when it holds no pet, when an ID appears twice, when a weight is outside its limits, when a dose names a photo that is not in its pet's `booklet`, or when a pet names a vet that is not in `vets`. A photo whose file is missing is not damage: the owner is told how many are missing. A damaged file is never restored in part.

**Changing the format:** a new field must be optional, so older files stay readable. Raise `version` only when an older app would misunderstand the file, and add a sample here each time. Version 2 was raised because an app that only knows version 1 would drop the booklet photos without a word, version 3 because an older app would drop the vets, and version 4 because it would drop the weights.

## Samples

- `version-1.json` and `version-1.zip`: two pets with everything that version 1 can hold. The zip also has the photo.
- `version-2.json` and `version-2.zip`: a pet with three booklet photos: one that two doses came from, one without dates and one marked as done.
- `version-3.json`: two pets, a vet with two numbers and one without any, a booked visit, a later reminder, and a dose from a vet that is not saved any more.
- `version-4.json`: a pet with three weights, two of them on one day, and no vaccine.
- `newer-version.json`: from a version that does not exist yet.
- `names.json`: which file names belong to the app, and which ones are removed.
