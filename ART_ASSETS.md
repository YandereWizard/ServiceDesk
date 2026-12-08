# Art drop-in

Missing files fall back to flat color or text. Replace a PNG, keep the name, and the next launch uses it.

Palette: navy `#121820` / `#161e28`, slate `#2a3848`, mint-teal `#3dba9c` / `#5ec4b0`, amber `#e0a030`, stress red `#d94c4c`, text `#e6edf2`.

## On screen

| File | Source size | Where it shows |
| --- | --- | --- |
| `assets/art/bg_title.png` | 1920×1080 | Title screen, behind the clock-in plate |
| `assets/art/bg_office_desk.png` | 1920×1080 | Full window behind the desk panels, and dimmed behind payday |
| `assets/art/death_screen.png` | 1920×1080 | Stress-death screen |
| `assets/art/stress_meter_frame.png` | 1200×96, transparent center | Drawn over the stress fill. The fill sits in the hollow, above the tick rail |
| `assets/art/portraits/<caller_id>.png` | 256×256 | 72×72 ticket portrait and the incoming-call chip |
| `assets/art/icons/icon_password.png` | 256×256 | Password-reset tickets |
| `assets/art/icons/icon_printer.png` | 256×256 | Printer tickets |
| `assets/art/icons/icon_vpn.png` | 256×256 | VPN tickets |
| `assets/art/icons/icon_software.png` | 256×256 | Software tickets |
| `assets/art/icons/icon_angry.png` | 256×256 | Outage tickets |
| `assets/art/icons/icon_money.png` | 256×256 | Title bank line, desk bank line, payday |
| `assets/art/grades/grade_S.png` | 256×256 | Grade card and the payday log |
| `assets/art/grades/grade_A.png` | 256×256 | Same |
| `assets/art/grades/grade_B.png` | 256×256 | Same |
| `assets/art/grades/grade_C.png` | 256×256 | Same |
| `assets/art/grades/grade_D.png` | 256×256 | Same |
| `assets/art/minigame/bg_hold.png` | 960×540 | Hold sorter backdrop |
| `assets/art/minigame/bubble.png` | 128×128 | Intact bubble on the hold header |
| `assets/art/minigame/bubble_popped.png` | 128×128 | Shown for a moment after a correct sort |

## Caller portraits

Six plates are reused across ten callers. The desk loads `portraits/<caller_id>.png`. The 512×512 plates are kept under `portraits/plates/` and are not loaded at runtime.

| Caller | Call | Plate |
| --- | --- | --- |
| `morgan_ellery` | Password, calm | `portrait_calm_employee.png` |
| `priya_raman` | Password, anxious | `portrait_rushed_intern.png` |
| `sam_okonkwo` | Printer, calm | `portrait_remote_worker.png` |
| `jordan_hale` | Printer, anxious | `portrait_confused_elder.png` |
| `alex_nguyen` | VPN, calm | `portrait_sales_rep.png` |
| `devon_park` | Software, calm | `portrait_sales_rep.png` (reused) |
| `casey_brooks` | Software, anxious | `portrait_rushed_intern.png` (reused) |
| `riley_cho` | VPN, angry | `portrait_angry_manager.png` |
| `harper_quinn` | Outage, angry | `portrait_angry_manager.png` |
| `quinn_vasquez` | Outage, angry | `portrait_angry_manager.png` |

## Still placeholders

These were not in the art set. They stay flat shapes in the same palette:

| File | Size | Use |
| --- | --- | --- |
| `assets/art/icons/icon_phone.png` | 64×64 | Optional softphone mark |
| `assets/art/icons/icon_stress.png` | 64×64 | 16×16 beside the stress label |
| `assets/art/icons/icon_kb.png` | 64×64 | Reserved |
| `assets/art/icons/icon_hold.png` | 64×64 | Reserved |
| `assets/art/minigame/bin_spam.png` | 128×128 | Spam bin |
| `assets/art/minigame/bin_todo.png` | 128×128 | To-do bin |
| `assets/art/minigame/bin_escalate.png` | 128×128 | Escalate bin |

The hold minigame is still the sorter. The bubble-wrap mat and bubbles are the backdrop and the correct-sort pop. The bins stay.
