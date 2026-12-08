# Service Desk — Design Thesis

This file is the design reference for Service Desk. Feature work, balance changes, and content plans follow it. If a change needs a new rule, update this file in the same pull request. [PLAYTEST.md](PLAYTEST.md) is how to run the current build. This file is what the game is for.

The playable build on main is milestone 1: one Monday on Northwave Floor 2 (`0.4.0-monday`). Later milestones in this file are still ahead of that slice. Where Monday and a pillar disagree, the pillar stays the target until this file changes. Numbers Monday already ships are recorded in the table below; they are the current slice, and the open questions say which of them are still a tune.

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

On the default mode you die from stress when the stress meter at the top of the screen hits 100. Death restarts that morning. The game checkpoints each day, so a failed day is replayed from that morning rather than from the start of the run.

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

The meter is at the top of the screen. Some answers and some calls add stress: angry callers, wrong answers, slow calls. At 100 on the default mode, you die and the morning checkpoint reloads.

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

Monday is on main (`0.4.0-monday`). This is the current slice. Later milestones below are still ahead of it.

| Area | Monday on main | Still ahead of this slice |
|------|----------------|---------------------------|
| Calls | Floor 2, one Monday, eight calls: Morgan (password), Sam (printer), Jordan (printer), Alex (VPN), Casey (software), Priya (password), Riley (VPN), Harper (outage, "nothing works", high stress). Devon (software) and Quinn (outage) are authored and benched in `data/shift_monday.json`, not on the headset. | More days, promotions, other floors |
| Flow | Accept or decline, type a greeting, type the name, diagnose from the KB, resolve in order or escalate, pick a close, then an S–D card | Speech for the greeting and the procedure steps |
| Grade | S–D. Weights: greeting 15, verification 15, fix 40, speed 15, tone 15. Cutoffs: S at 94, A at 84, B at 72, C at 60, otherwise D. Nothing below D. The card lists a reason per axis. Bonuses: S $72, A $48, B $28, C $12, D $0. | Whether this table survives the $3M tune (see Open questions) |
| Stress | Starts at 16. At 100 the death screen says you died at the desk and restarts this morning. Days already clocked out stay in the bank. The failed morning is not paid. | Hardcore, where death ends the run |
| Pay | $186 base plus the per-call bonus. Payday shows base, bonuses, the bank, and how many Mondays like this one sit between the player and $3M. The bank writes on clock-out to `user://career.cfg`. Eight S grades pay $186 + $576 = $762, not the ~$150,000 pacing average. | Investing, gambling, and a pay tune that can actually reach $3M in about 20 days |
| Relief | One low-risk game: sort a side-queue card into Spam / To-do / Escalate while the caller is on hold. A right bin eases stress by 1.2. A wrong bin adds 2. The call clock keeps running, so hold time costs the speed grade. Patience drains (faster on angry callers); emptying it adds stress. The sorter sits on the desk, and moves under the KB on the second window when that window is open. The SOP stays visible. There is no "getting caught." | Medium- and high-risk games, and a catch penalty |
| Voice | Baked espeak-ng placeholders for three personalities (calm, anxious, angry) across issue types, at `audio/calls/<personality>/<issue>/`. Mood is a field on the call; it does not get its own audio folder (Harper and Quinn share `angry/outage`). Morgan's password lines still live in `audio/calls/password_purge/`, including `ring_intro`. No live TTS. | A commercial-use license check, quality VO, and speech recognition |
| Input | Greeting, name, and close are typed. A greeting with a hello and an offer to help is a full mark (`Hi, how can I help?`). The name check ignores case and punctuation. Two misses and the call continues unverified. Mic push-to-talk records and does not recognize speech. | Offline speech. Names stay typed. |
| Camera | Optional webcam preview. The shift runs with it off. | Not a pillar |

## Later milestones

Each one extends the first playable and still follows the pillars.

1. **Speech recognition.** Offline checks for greeting and procedure phrases. Names stay typed. The type-only path stays.
2. **Medium- and high-risk relief games** on the second monitor, with the same rule: wins ease stress slowly, losses hurt, and the cost (time, getting caught) keeps them from being spammed.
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

- Monday starts each morning at 16. Later days may start somewhere else.
- How much stress each event adds across the full game. Monday has local values in the call JSON and the desk (wrong name, wrong diagnose, wrong step order, decline, hold snap, a bad sort). Getting caught does not exist yet. Those local values are the slice, not a locked table for later days.
- Settled for the default mode: at 100 you die at the desk and restart that morning. Hardcore is still later.

### Getting caught

- Who catches a player on a relief game (a lead, monitoring software, the caller hearing it), how often that happens at each risk tier, and the penalty (stress, a lost bonus, a strike, or worse). Monday has no catch.
- Whether the low-risk sorter can be caught, or only the medium- and high-risk games.
- Settled for Monday: hold time counts against the speed grade, because the call clock keeps running. Patience is per call (Morgan waits longer; Harper's drain is faster). Emptying it adds stress.
- Settled for Monday: the sorter does not cover the SOP. On the second window it sits under the ticket mirror and the KB, so the fix stays on screen. Whether a later game should hide the SOP is still open.

### Calls and grades

- Settled for Monday: eight calls, the five types, with repeats, Harper last. Devon and Quinn stay on the bench. Later days can use a different queue.
- Monday's weights are greeting 15, verification 15, fix 40, speed 15, tone 15. Cutoffs are S 94, A 84, B 72, C 60, otherwise D. Nothing scores below D. Whether tuning moves these is open; the $762 perfect day is the pressure on them.
- Settled for typed input: greeting is a keyword check (a hello plus an offer to help is full marks; a bare hello is partial; rudeness costs stress and drags tone). Tone is the closing line the player picks.
- Monday's name check ignores case and punctuation. Two misses and the call continues unverified. Nicknames versus the legal name are still open.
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
- Speech milestone: which phrases must match, how close a match must be, and how the type-only path is offered when there is no mic or the player turns speech off.

### Progression and modes

- What the later floors are, and what earns a promotion: days worked, average grade, or dollars saved.
- Unlimited mode: whether stress death still restarts the morning, and whether any other goal replaces $3M.
- Hardcore: death ends the run. Confirm that the run's bank is wiped, that the mode is chosen at the start, and whether a dead hardcore run is kept as a record.

### Pace and tone

- Monday is not a hard 12-minute clock. The day ends when the eight calls end. Each call has a target time; past it, stress creeps up (`overtime_stress`). The README's "about 12 minutes" is a play estimate. Whether a later day cuts pay for running long is still open.
- Monday is still pitched as workplace comedy, and the fail state is a death screen ("You died at the desk"). How sharp that stays, and whether the comedy voice stays, is open.

## Using this document

Name the pillar a feature serves. When a feature needs a rule this file does not have, add the rule here in the same change. Balance numbers stay in the open questions until they are chosen and written down.
