# Service Desk — Design Thesis

This file is the design reference for Service Desk. Feature work, balance changes, and content plans follow it. If a change needs a new rule, update this file in the same pull request. [PLAYTEST.md](PLAYTEST.md) is how to run the current build. This file is what the game is for.

The playable build is milestone 1 extended through Tuesday (`0.5.0-week`): Monday and one harder morning on Northwave Floor 2. Later milestones in this file are still ahead of that slice. Where the shipping slice and a pillar disagree, the pillar stays the target until this file changes. Numbers the slice already ships are recorded in the table below; they are the current slice, and the open questions say which of them are still a tune.

Designer: Phillip.

## Thesis

ServiceDesk is a stress-management sim where you take support calls to earn your way to a $3M retirement. Every call is a judgment test, and every dollar is a choice between safety, sanity and risk.

Safety is the by-the-book close: greet, verify, follow the SOP, fix the issue. Sanity is the stress meter, and the relief you buy by putting someone on hold. Risk is the shortcut that gets you to the number faster: a sloppy call, a game on the second monitor, a bet in the in-game market. Each path can move the retirement fund or end the day.

## Core pillars

These decisions are locked until this file changes.

### Setting

One company: Northwave Corp. The job gets harder over time. Promotions later unlock new accounts, shown as new floors. The first release is a typical IT help desk only.

### Win

Reach $3,000,000 and retire.

The base game loop is about four hours: on the order of 20 workdays at about 12 minutes each. Hitting $3M on that clock takes roughly $150,000 per in-game day on average, from base pay, call bonuses, and investing together. That daily figure is a pacing target to tune, not a final rate. Twenty days at that average lands on $3M.

Unlimited mode, a later milestone, takes the $3M finish line off. The job continues.

### Lose

On the default mode you die from stress when the stress meter hits 100. Death restarts that morning. The game checkpoints each day, so a failed day is replayed from that morning rather than from the start of the run.

A later Hardcore mode makes death end the run.

### Pay

Each day pays a base rate, plus bonus money for good call scores. A finished day shows an end-of-day summary and updates the bank balance.

### Call scoring

Every call is graded on:

- greeting
- verifying the caller
- the correct fix
- speed
- tone

The result is a letter from S down to D, with clear feedback on why that letter was given. The letter sets the bonus for that call.

### Verification

The player types the caller's name and must get it right. Name entry stays typed after speech recognition exists. Speech never replaces the name check.

### Speech

A later milestone adds offline speech recognition. The player speaks the greeting and the procedure steps — for example, "Thank you for calling Northwave, this is..." — and the game checks for key phrases.

A type-only path always remains, for accessibility and for play without a microphone. A call can always be finished by typing.

### Stress

The meter is the Your stress widget in the right column of the HelpNow desk. Some answers and some calls add stress: angry callers, wrong answers, slow calls. At 100 on the default mode, you die and the morning checkpoint reloads.

### Stress relief

Games on the second monitor are played while a caller is on hold. There are three games, at low, medium, and high risk.

- Winning lowers stress slowly over time.
- Losing raises stress. A loss during an already stressful call spikes it.

Relief has a cost, in time and in the risk of getting caught, so it cannot be used as a free reset. The first playable ships the low-risk game only.

### Money

In-game fake investing (stock-market style) and fake gambling exist so the player can reach $3M faster. The currency is in-game only. Nothing in the game is sold for real money. There are no loot boxes.

Expect a Simulated Gambling content descriptor (Teen+). Investing and gambling are later milestones, not part of the first playable.

### Voices

All calls are voiced by AI, with a wide variety of lines. Lines are pre-generated and baked from caller personality × issue type × mood, the same way the existing `ring_intro` line is baked for Password Purge. The shipped game plays those files. It does not synthesize speech live (latency, cost, moderation).

Before a commercial ship, check the voice tool's license for commercial use. Disclose AI-generated content on the Steam page.

## First playable scope (milestone 1)

One complete IT help desk workday, about 12 minutes. All player input is typed. This milestone includes one low-risk relief game, pay, stress death, and baked voices for a small cast. It leaves out speech recognition, the medium- and high-risk games, investing, gambling, promotions, unlimited mode, and hardcore mode.

### The five calls

1. Password reset / locked account.
2. Printer not working.
3. VPN or Wi-Fi can't connect.
4. Software install request.
5. Angry manager, "nothing works." High stress.

### Call flow

1. Greet the caller.
2. Verify them by typing their name correctly.
3. Identify the problem.
4. Follow the knowledge base / SOP on the second monitor.
5. Resolve the issue, or escalate it.
6. Close the call.
7. Show an S–D grade and the reason for it. The grade pays a bonus on top of the day's base rate.

### Systems in this milestone

- Stress meter. At 100 the player dies and restarts that morning.
- Base daily pay, per-call bonuses, an end-of-day summary, and a bank balance.
- One low-risk stress-relief game on the second monitor, available while a caller is on hold. A win eases stress slowly. A loss costs stress. Using it costs time.
- Pre-made AI voice lines for about three caller personalities across the five call types. Playback is baked audio under `audio/calls/<voice_dir>/<line_id>.ogg`.

### What main ships now

F5 opens `0.8.0-loop`: a HelpNow main menu, three save slots plus an end-of-day autosave, and a compact desk. The classic HelpNow workspace (the table below) is still in the project and still covered by the headless smoke test. It is not the boot path.

The compact desk shows the caller card, the open ticket and its steps, the stress bar, the pay counter, and a daily-goals dropdown. While the line is ringing, that left card is the softphone: "Incoming call...", a green Answer that shakes in short bursts, and a red Decline. The ring loop plays on the Ring bus until Answer or Decline. The phone icon still rings and shakes, and the badge on it is still the queue. Decline once and they call back. Decline again and the queue forces the call through, with stress both times. Caller lines play a baked clip when `audio/calls/<voice_dir>/<line_id>` exists, and otherwise Windows (or the host OS) speaks them with `DisplayServer.tts_speak`. Pitch and rate follow the personality. The caller-voices slider is the Voice bus for clips and the TTS volume argument. Captions stay on the ticket. Speech stops when the call ends or the player moves on. If the host has no TTS voices, one log line says so and the captions remain. Metrics move to the end-of-day card: handle time, first-call resolution, customer rating, pay, and the combo streak.

The ticket stepper is Intro, Caller Intro, Info Gathering, Fix, Resolution. Intro is the player's greeting. Hold push-to-talk, or type: a thanks, "service desk", and help, in any order. A pass toasts `✓ Greeting checked: passed` and chimes. A miss or a skip dings the rating and does not block the call. The same check runs on a closing line before the resolution code. Caller intro is the caller explaining, then the name. The right name pulls the account and reveals the portrait. A wrong name can ask them to repeat it. The first repeat costs a little patience and no stress. The second is slower, spelled out, and mildly annoyed. The third wrong name looks the account up, toasts `Looked them up for you (+stress)`, and adds stress. There is no separate directory confirmation. A social engineer still flags the caller ID in the notes under the name, and the Fix step is where you change the account or escalate to security. Push-to-talk shows a live "You:" caption and does not type into a field unless the player clicked it, pressed Tab, or chose Type instead. If no speech model is installed, the caption says `mic transcription unavailable` once. Info gathering is the questions, plus the knowledge base on a complex call. The notes panel keeps a short timestamped trail: the issue, facts from the answers, what you tried, and a "Sounds like" hint.

A call is four steps after that greeting. Verify: type the name. A match pulls department and employee ID from `data/loop/directory.json`. About one call in fifteen is a social engineer whose detail does not match. Changing that account anyway is a stress hit, a pay penalty, and an incident line on the report. Sending it to security pays a bonus. Ask: two or three questions from the call's list. Fix: one best action, one partial action that pays less and comes back as a callback the next morning, and wrong actions that add stress. Escalating is always allowed, pays less, and misses first-call resolution. A simple call that gets escalated is dinged harder than a complex one. Close: one resolution code, a RESOLVED stamp, and the pay counter ticks. About one call in five is complex and adds a keyword search over `data/loop/kb.json` before the toolbox. The right article is a short walkthrough. Clean closes raise a pay multiplier. A wrong fix or a failed name check breaks it. Monday is six simple calls. Later mornings add volume, shorter patience, harder personalities, and more complex calls. Content is 25 simple calls, 10 complex calls, 2 social-engineer calls, and 15 articles.

The classic slice below is `0.7.0-helpnow` (Monday, Tuesday, three second-monitor games, and the full HelpNow workspace). Later milestones are still ahead of both paths where this table says so.

| Area | Shipping slice | Still ahead of this slice |
|------|----------------|---------------------------|
| Calls | Floor 2. Monday, eight calls: Morgan (password), Sam (printer), Jordan (printer), Alex (VPN), Casey (software), Priya (password), Riley (VPN), Harper (outage). Devon and Quinn stay on the Monday bench. Tuesday, eight harder calls: Nora (email), Ines (printer), Lee (VPN), Avery (password), Remy (software), Omar (wifi), Chris (VIP badge), Sloane (fileshare). The HUD shows the day. Past Tuesday the schedule repeats Tuesday. | More days, promotions, other floors |
| Flow | Ring until accept or decline. Greeting. Name (identity stays hidden until it matches). Three useful questions unlock the real causes. Diagnose, resolve in order or escalate, close, then an S–D card. A 15-second break (Ready skips it) before the next ring. | Speech that is bundled, so it works with no extra install |
| Identity | Portrait is a question mark. Issue, account, and the real SOP stay hidden until the typed or spoken name matches. `caller_id_percent` is 0 in both shift files. A settings override can show a number and a likely name on that fraction of calls. The player still types the name to confirm. | A non-zero default percent |
| Grade | S–D. Once intake is tracked: greeting 13, verification 13, intake 12, fix 37, speed 12, tone 13. Cutoffs: S at 94, A at 84, B at 72, C at 60, otherwise D. Nothing below D. Patience left is 20% of the tone score. A hang-up is a D and pays $0. Bonuses: S $72, A $48, B $28, C $12, D $0. | Whether this table survives the $3M tune (see Open questions) |
| Stress | Monday starts at 16. Tuesday starts at 20. The meter is the Your stress widget on the right of the HelpNow desk (same 100 = death). At 100 the death screen says you died at the desk and restarts **that** morning. Days already clocked out stay in the bank. The failed morning is not paid. The between-call break eases stress by 0.35 per second. | Hardcore, where death ends the run |
| Patience | A bar on the Call widget, next to the caller. Calm waits longest, then anxious, then angry; the VIP is shorter, and Tuesday is shorter than Monday. Hold, a long idle, and an irrelevant question drain it faster. Crossing a threshold plays an impatience line and adds stress. At 0 the caller hangs up. | A locked table for every later day |
| Pay | $186 base plus the per-call bonus, both days. Payday shows base, bonuses, the bank, and how many shifts like this one sit between the player and $3M. Clock-out writes `user://career.cfg` (bank, days finished, day index, calls taken, stress deaths). Eight S grades pay $186 + $576 = $762, not the ~$150,000 pacing average. | Investing, gambling, and a pay tune that can actually reach $3M in about 20 days |
| Relief | The hold sorter stays on the desk: a right bin eases stress by 1.2, a wrong bin adds 2, and hold time still costs the speed grade. The second monitor is a separate surface with three games. Low: Auto Slicer, cuts ease stress and a miss never adds any. Medium: Saucer Rampage, kills and wave clears ease stress, dying adds a little. High: Tower Defense IT, an early wave and a clear ease a lot, a breach adds stress, and it keeps running during a call. The numbers are the slice tune in `data/minigame_balance.json`, not a locked table. The desk SOP stays on the ticket. The game screen has an SOP button. There is no "getting caught." | A catch penalty |
| Audio | The slim desk ring is synthesized in `scripts/ringtone.gd` (Modern softphone, Desk phone, Classic) and loops on the Ring bus until accept or decline. Hold music (`audio/sfx/hold_music.wav`) loops while the sorter is up. Both are original synthesis, public domain (CC0). See `data/audio/CREDITS.md`. | — |
| Voice | Baked espeak-ng placeholders for three personalities across issue types, including Tuesday's new types and the intake / impatience lines, at `audio/calls/<voice_dir>/<line_id>.ogg`. Harper and Quinn still share `angry/outage`, so those spoken lines match. Morgan's password lines still live in `audio/calls/password_purge/`. | A commercial-use license check and quality VO |
| Input | Greeting, name, questions, and close can be typed. Number keys 1–4 pick a choice. Enter sends the line or confirms choice 1. H holds. G opens daily goals. Hold **V** (or Space when a field is not focused) records from the selected mic. On Windows, push-to-talk uses the built-in System.Speech recognizer (`tools/win_speech.ps1`). Nothing to install. Settings says `Built-in speech: ready`. Linux and macOS type, or use the optional `tools/stt_helper.py` (Vosk or whisper.cpp). Settings can still store a Python path for that fallback. A spoken name matches if case, punctuation, and a small edit distance line up. The player confirms before the line is sent. Settings (title or Esc) pick the theme (Light, Dark, Help Desk '98), a layout preset, the input device, a live meter, and master / ring / music / voice. Theme and layout are saved in `user://settings.cfg` and apply live. `audio/driver/enable_input` is on. | A model shipped with the game, so speech works on a fresh install |

## Later milestones

Each one extends the first playable and still follows the pillars.

1. **Speech recognition, finished.** The desk already records and calls a local helper. What is left is a model in the repo (or a documented install that playtesters actually have) and phrase checks on the procedure steps. Typing stays.
2. **Medium- and high-risk relief games.** Shipped in this slice as Saucer Rampage and Tower Defense IT, plus Auto Slicer on the low card. Wins ease stress, losses hurt, and the per-second cap in the balance file keeps slicing and killing from wiping the meter. Getting caught is still not in. The milestone item that remains is the catch.
3. **Fake investing and fake gambling.** In-game currency only. No real-money purchases. No loot boxes. Ship with the Simulated Gambling descriptor.
4. **The full run.** About 20 days, about four hours, aimed at $3M. Tune pay, bonuses, and returns so a full run can get there.
5. **Unlimited mode.** The $3M finish line is gone.
6. **Promotions and new floors.** New Northwave accounts after the IT help desk. The company stays Northwave.
7. **Hardcore mode.** Death ends the run.

## Open questions

Unset on purpose. A feature pull request should leave these alone, or close one by editing this list, rather than picking a number in code and treating it as canon.

### Economy

- The ~$150,000 per in-game day is the average that makes 20 days add up to $3M. Monday does not pay that. Its table is $186 base plus S $72 / A $48 / B $28 / C $12 / D $0, so eight perfect calls bank $762. The split between that table, a later raise, and investing is open. A player who never invests or gambles cannot retire in about 20 Mondays on the numbers shipping now.
- Whether Monday's base rate and letter bonuses stay, or get retuned once investing exists.
- Settled by Monday: a new career starts at $0, death before clock-out drops that day's pay, and finished days stay in the bank (`user://career.cfg`).

### Failure and checkpoints

- Monday starts at 16. Tuesday starts at 20. Later days may start somewhere else.
- How much stress each event adds across the full game. Monday has local values in the call JSON and the desk (wrong name, wrong diagnose, wrong step order, decline, hold snap, a bad sort). Getting caught does not exist yet. Those local values are the slice, not a locked table for later days.
- Settled for the default mode: at 100 you die at the desk and restart that morning. Hardcore is still later.

### Getting caught

- Who catches a player on a relief game (a lead, monitoring software, the caller hearing it), how often that happens at each risk tier, and the penalty (stress, a lost bonus, a strike, or worse). Monday has no catch.
- Whether the low-risk sorter can be caught, or only the medium- and high-risk games.
- Settled for this slice: hold time counts against the speed grade, because the call clock keeps running. Patience is a visible bar with a per-caller rate (calm, anxious, angry, VIP, and a Tuesday cut). Hold, idle, and a useless question drain it faster. Emptying it hangs the caller up, grades the call D, and adds stress. Impatience lines add a little stress on the way down.
- Settled for this slice: the sorter stays on the desk and does not cover the SOP. The games do not cover it either. The second monitor has an SOP button that shows the ticket's current text. Who catches a player, and whether a later game should hide that SOP, are still open.

### Calls and grades

- Settled for Monday: eight calls, the five types, with repeats, Harper last. Devon and Quinn stay on the bench.
- Settled for Tuesday: eight calls, lower patience, one VIP (Chris, badge), and four types Monday did not have (email, wifi, badge, fileshare). Sloane's fileshare is the escalate trap. Pay stays $186. After Tuesday the schedule repeats that file. More days can still use a different queue.
- The untracked five-axis weights (greeting 15, verification 15, fix 40, speed 15, tone 15) remain for a call that never entered intake. The desk always tracks intake, so a played call uses greeting 13, verification 13, intake 12, fix 37, speed 12, tone 13. Cutoffs are S 94, A 84, B 72, C 60, otherwise D. Nothing scores below D. Whether tuning moves these is open; the $762 perfect day is the pressure on them.
- Settled: three relevant answers unlock the real causes. Fewer, and the buttons stay vague. An irrelevant question costs patience (and a little stress) and lowers the intake score. Two failed name checks skip intake and score it at 0.
- Settled for typed input: greeting is a keyword check (a hello plus an offer to help is full marks; a bare hello is partial; rudeness costs stress and drags tone). Tone is the closing line the player picks.
- The name check ignores case and punctuation, and allows a small edit distance (one character, or two when the name is long). A first name alone does not pass. Two misses and the call continues unverified. Nicknames versus the legal name are still open.
- Settled: after a grade that is not the last call, the desk waits 15 seconds. Stress eases by 0.35 per second. Ready skips the wait. The last call goes straight to payday.
- Settled for this queue: Harper's outage is a correct escalate (the checklist is a trap). Escalating a call the SOP can fix is a weaker grade. Future call types still need the same call-by-call rule.

### Relief

- Settled for Monday: the low-risk game is the side-queue sorter (Spam / To-do / Escalate).
- A right bin eases stress by 1.2. A wrong bin adds 2, on a calm call or an angry one. The pillar still says a loss during a stressful call should spike harder. Monday does not do that yet.
- Monday's anti-spam is the clock plus patience, not a cooldown and not a catch. Getting caught is still undefined.

### Investing and gambling

- When they are available: after hours only, or during a shift as well.
- Whether the fund can hit zero or go negative, and whether trades are limited per day.
- Whether the high-risk relief game and the gambling table are one activity or two.
- Final Steam wording for the Simulated Gambling descriptor, the Teen+ intent, and the AI-generated content disclosure. The bans on real-money purchases and loot boxes are already decided.

### Voice and speech

- Monday's bake is three personalities (calm, anxious, angry) times issue type, as espeak-ng placeholders. Mood is stored on the caller and does not get its own lines, so Harper and Quinn share `angry/outage`, and Morgan's password lines stay in `audio/calls/password_purge/`. Whether mood should multiply the matrix is still open.
- Which bake tool is allowed for a commercial release. The repo can bake with espeak-ng, Piper, ElevenLabs, or OpenAI. This document does not clear any of them for ship. Playback of baked files is the runtime path.
- Speech: on Windows, push-to-talk uses System.Speech through `tools/win_speech.ps1` (no Python and no model download). A keyword grammar covers the greeting, the closing line, and the name-repeat phrase, and dictation loads when that Windows language feature is installed. Linux and macOS still use optional `tools/stt_helper.py` (Vosk or whisper.cpp). Neither of those models ships in the repo. Typing stays available either way. The live caption, the greeting check, and the notes use the text that backend returns. The transcript fills the field and does not auto-send.

### Progression and modes

- What the later floors are, and what earns a promotion: days worked, average grade, or dollars saved.
- Unlimited mode: whether stress death still restarts the morning, and whether any other goal replaces $3M.
- Hardcore: death ends the run. Confirm that the run's bank is wiped, that the mode is chosen at the start, and whether a dead hardcore run is kept as a record.

### Pace and tone

- Monday is not a hard 12-minute clock. The day ends when the eight calls end. Each call has a target time; past it, stress creeps up (`overtime_stress`). The README's "about 12 minutes" is a play estimate. Whether a later day cuts pay for running long is still open.
- Monday is still pitched as workplace comedy, and the fail state is a death screen ("You died at the desk"). How sharp that stays, and whether the comedy voice stays, is open.

## Using this document

Name the pillar a feature serves. When a feature needs a rule this file does not have, add the rule here in the same change. Balance numbers stay in the open questions until they are chosen and written down.
