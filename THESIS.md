# Service Desk — Design Thesis

This file is the design reference for Service Desk. Feature work, balance changes, and content plans follow it. If a change needs a new rule, update this file in the same pull request. [PLAYTEST.md](PLAYTEST.md) is how to run the current build. This file is what the game is for.

The playable build today is a vertical slice (Password Purge, project version `0.3.0-demo`). Where that slice and this document disagree, this document is the target.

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
- Pre-made AI voice lines for about three caller personalities across the five call types. Playback is baked audio, following the `audio/calls/<id>/<line_id>.ogg` pattern already used for `ring_intro`.

### What the prototype already does

Use this when scoping milestone 1. Extend the slice; the grade scale, the fail state, and the single-call scope change to match the sections above.

| Area | Prototype today (`0.3.0-demo`) | Milestone 1 target |
|------|--------------------------------|--------------------|
| Calls | One call: Password Purge (caller Morgan Ellery, stale MFA / locked account) | Five call types, one workday |
| Flow | Accept or decline, type the name, diagnose, resolve steps in order, grade card | Greet, verify, identify, follow the KB, resolve or escalate, close, grade |
| Grade | A–F from name, diagnose, resolve, and speed. Greeting and tone are unscored | S–D from greeting, verification, correct fix, speed, and tone, with a written reason |
| Stress | Bar at the top. Starts at 20. At 100 the shift ends (manager override) | At 100 you die and restart that morning |
| Pay | Score points only. No wages, bonus, or bank | Base daily pay, grade bonus, end-of-day summary, bank balance |
| Second window | Northwave Knowledge Base plus a live ticket mirror | KB / SOP, plus one low-risk game while the caller is on hold |
| Voice | Baked Password Purge lines, including `ring_intro`, as espeak-ng placeholders | Baked lines for ~3 personalities × 5 call types |
| Input | Name is typed (case-insensitive, a few tries, then the call continues). Mic push-to-talk records and does not recognize speech | Typing for every step. Speech stays a later milestone |
| Camera | Optional webcam preview. The loop runs with it off | Unspecified. Leave it optional; it is not a pillar |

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

- The ~$150,000 per in-game day is the average that makes 20 days add up to $3M. The split between base pay, letter bonuses, and investing is open. Decide whether a player who never invests or gambles can still retire inside the four-hour run.
- The actual base rate, and the bonus paid for each letter S through D.
- The day-1 starting balance. Assumed until changed: death before the end-of-day summary drops that day's pay, the morning bank is restored, and finished days stay banked.

### Failure and checkpoints

- Starting stress each morning. The prototype starts at 20.
- How much stress each event adds: angry caller, wrong answer, slow call, declining a call, getting caught. The prototype has local values (wrong name, wrong diagnose, wrong step order, decline). Those are not the shipping table.
- The fail presentation at 100. The thesis says you die. The prototype ends the shift with a manager override.

### Getting caught

- Who catches a player on a relief game (a lead, monitoring software, the caller hearing it), how often that happens at each risk tier, and the penalty (stress, a lost bonus, a strike, or worse).
- Whether the low-risk game can be caught, or only the medium- and high-risk games.
- Whether time on hold counts against the speed grade, and how long a caller waits before the hold itself adds stress.
- Whether the relief game covers the SOP on the second monitor, so the fix and the game are not on screen together.

### Calls and grades

- The shape of the milestone 1 day: one call of each of the five types, or a short queue drawn from those types. Older notes mention a six-call shift. Reconcile that with these five types.
- Cutoffs and weights for greeting, verification, fix, speed, and tone. Whether any result sits below D.
- How greeting and tone are scored while input is still typed: an exact phrase, a keyword list, or a chosen reply.
- Name-check rules: case, punctuation, a nickname versus the legal name, and how many misses happen before escalation. The prototype lowercases, strips whitespace, and allows a few attempts before the call moves on.
- When escalation is the correct close, with full credit, and when it is a failed ticket.

### Relief

- What the low-risk game actually is.
- The rate, duration, and cap for "winning lowers stress slowly." A loss during a high-stress call should hurt more than a loss on a calm call; the amounts are open.
- The milestone 1 limit that keeps the game from being spammed, before a "caught" system exists: a cooldown, once per call, or hold time that hurts the grade. A time cost is required even while getting caught is still undefined.

### Investing and gambling

- When they are available: after hours only, or during a shift as well.
- Whether the fund can hit zero or go negative, and whether trades are limited per day.
- Whether the high-risk relief game and the gambling table are one activity or two.
- Final Steam wording for the Simulated Gambling descriptor, the Teen+ intent, and the AI-generated content disclosure. The bans on real-money purchases and loot boxes are already decided.

### Voice and speech

- How many moods are in the milestone 1 bake. The cast is about three personalities across five issue types; each mood multiplies the line count. The prototype bakes one call, with espeak-ng placeholders.
- Which bake tool is allowed for a commercial release. The repo can bake with espeak-ng, Piper, ElevenLabs, or OpenAI. This document does not clear any of them for ship. Playback of baked files is the runtime path.
- Speech milestone: which phrases must match, how close a match must be, and how the type-only path is offered when there is no mic or the player turns speech off.

### Progression and modes

- What the later floors are, and what earns a promotion: days worked, average grade, or dollars saved.
- Unlimited mode: whether stress death still restarts the morning, and whether any other goal replaces $3M.
- Hardcore: death ends the run. Confirm that the run's bank is wiped, that the mode is chosen at the start, and whether a dead hardcore run is kept as a record.

### Pace and tone

- Whether the 12-minute day is a hard clock. If calls run long, either the day runs long, or overtime adds stress and cuts pay.
- The prototype is pitched as workplace comedy. This thesis is a stress sim in which you can die. How sharp that death is, and whether the comedy voice stays, is open.

## Using this document

Name the pillar a feature serves. When a feature needs a rule this file does not have, add the rule here in the same change. Balance numbers stay in the open questions until they are chosen and written down.
