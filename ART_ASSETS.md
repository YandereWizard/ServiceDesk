# Art drop-in

The desk draws flat color if a file is missing. Drop a PNG at the path below and the next launch uses it. No scene edit.

Displayed sizes are smaller than the source so a replacement can stay sharp.

| File | Source size | On screen |
| --- | --- | --- |
| `assets/art/bg_office_desk.png` | 1280×720 | Full window, behind the panels |
| `assets/art/portraits/morgan_ellery.png` | 256×256 | 72×72 ticket portrait |
| `assets/art/portraits/priya_raman.png` | 256×256 | 72×72 |
| `assets/art/portraits/sam_okonkwo.png` | 256×256 | 72×72 |
| `assets/art/portraits/jordan_hale.png` | 256×256 | 72×72 |
| `assets/art/portraits/alex_nguyen.png` | 256×256 | 72×72 |
| `assets/art/portraits/riley_cho.png` | 256×256 | 72×72 |
| `assets/art/portraits/casey_brooks.png` | 256×256 | 72×72 |
| `assets/art/portraits/devon_park.png` | 256×256 | 72×72 |
| `assets/art/portraits/harper_quinn.png` | 256×256 | 72×72 |
| `assets/art/portraits/quinn_vasquez.png` | 256×256 | 72×72 |
| `assets/art/icons/icon_phone.png` | 64×64 | Optional softphone mark |
| `assets/art/icons/icon_stress.png` | 64×64 | 16×16 beside the stress label |
| `assets/art/icons/icon_kb.png` | 64×64 | Reserved for the KB header |
| `assets/art/icons/icon_hold.png` | 64×64 | Reserved for the Hold control |
| `assets/art/minigame/bin_spam.png` | 128×128 | Spam bin on the hold sorter |
| `assets/art/minigame/bin_todo.png` | 128×128 | To-do bin |
| `assets/art/minigame/bin_escalate.png` | 128×128 | Escalate bin |
| `assets/art/minigame/bg_hold.png` | 960×540 | Reserved hold-panel backdrop |

Portrait file names match `caller_id` in `data/calls/*.json`. A new caller needs a new `caller_id` and a PNG with that name.

The files in the repo today are flat placeholders (a shirt-and-head block, a two-monitor desk, simple bin cards). Replace the file, keep the name.
