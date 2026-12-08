#!/usr/bin/env python3
"""Write Monday call graphs + the voice-line manifest.

Spoken strings for a shared personality/call_type live in one script so every
variant that points at the same voice_dir stays caption-locked to the clip.
password_purge.json keeps its original baked lines and only gains new beats.
"""

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CALLS = ROOT / "data" / "calls"
MANIFEST = ROOT / "data" / "voice" / "manifest.json"

MOOD_BY_ID = {
    "ring_intro": "opening",
    "name_correct": "relieved",
    "name_wrong": "annoyed",
    "greet_ack": "softening",
    "greet_bad": "offended",
    "resolve_success": "relieved",
    "resolve_partial": "uneasy",
    "resolve_wrong": "frustrated",
    "escalate": "resigned",
    "close_ack": "grateful",
    "close_mid": "flat",
    "close_curt": "clipped",
    "hold_warn": "impatient",
}

PERSONALITY_VOICE = {
    "calm": {"espeak_voice": "en-us+f3", "espeak_speed": 148},
    "anxious": {"espeak_voice": "en-us+f4", "espeak_speed": 176},
    "angry": {"espeak_voice": "en-us+m3", "espeak_speed": 138},
}


def close_choices(ack: str, mid: str, curt: str) -> list[dict]:
    return [
        {
            "id": "pro",
            "text": "Glad you're set. I'll note the steps on the ticket so you don't have to repeat them.",
            "tone": 100,
            "reply": ack,
            "line_id": "close_ack",
        },
        {
            "id": "brief",
            "text": "You're good to go. Ping the queue if it acts up again.",
            "tone": 82,
            "reply": mid,
            "line_id": "close_mid",
        },
        {
            "id": "curt",
            "text": "It's done. I have to take the next call.",
            "tone": 34,
            "reply": curt,
            "line_id": "close_curt",
        },
    ]


def roasts(kind: str) -> dict:
    table = {
        "calm": {
            "S": "Lead: Clean ticket. The caller sounded like a person at the end. Rare.",
            "A": "Lead: Solid close. QA would sign this without a meeting.",
            "B": "Lead: It got fixed. The path there was a little scenic.",
            "C": "Lead: Closed, with notes. Several notes.",
            "D": "Lead: We survived. The runbook did not.",
        },
        "anxious": {
            "S": "Lead: You kept them from vibrating through the phone. Textbook.",
            "A": "Lead: Good work. They may even unclench before lunch.",
            "B": "Lead: Resolved. They are still emailing you 'just to confirm'.",
            "C": "Lead: Ticket closed. Their heart rate was not.",
            "D": "Lead: They're calling back. Bring a softer voice.",
        },
        "angry": {
            "S": "Lead: You de-escalated a manager. HR would like a word, the good kind.",
            "A": "Lead: Firm and correct. Nobody got reimaged. Growth.",
            "B": "Lead: Fixed, but QA could hear your soul leave.",
            "C": "Lead: The ticket is shut. The relationship is on a PIP.",
            "D": "Lead: They're on with your manager now. Good luck.",
        },
    }
    return table[kind]


def script_password_anxious() -> dict:
    return {
        "ring": {
            "caption": "*ring ring* — Floor 2 inbound",
            "intro": "Hi, hi, sorry. I changed my password this morning and now the laptop says the account is locked. I have a client call in ten minutes and I cannot get into mail.",
            "line_id": "ring_intro",
        },
        "name_check": {
            "hint": "Caller name is on the ticket. Type it exactly. Spelling counts.",
            "wrong_reply": "No, that's not my name. Please look at the ticket again. I'm already shaking.",
            "wrong_line_id": "name_wrong",
            "correct_reply": "Yes, that's me. Thank you. I was worried you had the wrong person.",
            "correct_line_id": "name_correct",
            "max_attempts": 2,
            "stress_wrong": 11,
        },
        "greet": {
            "hint": "Type your greeting. QA scores a hello plus an offer to help.",
            "ack_good": "Oh, a real greeting. Okay. Okay. I can do this.",
            "ack_good_line_id": "greet_ack",
            "ack_bad": "Did you just snap at me? I called support, not a wall.",
            "ack_bad_line_id": "greet_bad",
        },
        "diagnose": {
            "prompt": "They retried the new password until the directory locked the account. The KB wants the lockout, not a keyboard myth. What's the cause?",
            "choices": [
                {
                    "id": "lockout",
                    "text": "Directory lockout from repeated tries. The password is probably fine. The account is not.",
                    "correct": True,
                    "reply": "The lockout timer. Yes. I retried until it yelled at me. That would do it.",
                    "line_id": "diagnose_lockout",
                    "stress": 0,
                },
                {
                    "id": "caps",
                    "text": "Caps Lock. Ask them to reboot and try a different keyboard.",
                    "correct": False,
                    "reply": "Caps Lock is off. I checked. Please don't make me check again.",
                    "line_id": "diagnose_caps",
                    "stress": 11,
                },
            ],
        },
        "resolve": {
            "prompt": "Follow the KB in order. Escalating leaves them locked out for the client call.",
            "steps": [
                {"id": "unlock", "text": "Clear the lockout in Northwave AD. Do not set a random password yet."},
                {"id": "temp", "text": "Issue a one-time password and force a change at next sign-in."},
                {"id": "verify", "text": "Watch them open mail once before you hang up."},
            ],
            "wrong_order_stress": 8,
            "success_reply": "I'm in. Mail is opening. I might actually make the client call.",
            "success_line_id": "resolve_success",
        },
        "escalate": {
            "label": "Escalate to Tier 2",
            "correct": False,
            "reply": "You're sending me to someone else? I don't have ten minutes, but fine. Fine.",
            "line_id": "escalate",
            "stress": 8,
        },
        "close": {
            "prompt": "Close the call. The sentence you pick is your tone score.",
            "choices": close_choices(
                "Thank you. Seriously. I'll write the temporary password down somewhere that isn't a sticky note. Probably.",
                "Okay. Okay. I'll ping if mail locks me out again. It won't. I hope.",
                "Right. Bye. I'll just sit here and be calm. I won't.",
            ),
        },
        "hold": {
            "line_id": "hold_warn",
            "text": "Hello? Are you still there? The hold music is making it worse.",
            "patience": 18,
            "drain": 1.0,
            "snap_stress": 12,
        },
    }


def script_printer(anxious: bool) -> dict:
    if anxious:
        ring = "The printer by people ops is eating the close packet. It says printing, then error, then printing again. I have to file this today."
        name_bad = "That's not me. Sorry. Sorry. The ticket is mine, I promise, just not that name."
        name_ok = "Yes. You found me. Please tell me this is fixable."
        greet_ok = "Hi. Thank you. I needed a human voice."
        greet_bad = "Okay, wow. I'm stressed enough without the tone."
        diag_ok = "Stuck job. Yes. I kept hitting reprint, which I now regret."
        diag_bad = "Don't replace it, please. Facilities takes a week. The lights are on."
        success = "It printed. The whole packet. I could cry. I won't. Maybe."
        esc = "Another queue? I can wait if I have to. I hate waiting. I'll wait."
        ack = "Thank you. You're on my good list. It's a short list today."
        mid = "Okay. I'll stand here and watch it until the packet finishes. Thank you."
        curt = "Yep. Got it. I'll just stare at the printer until it misbehaves again."
        hold = "Hello? The hold loop restarted. Is that bad? It feels bad."
        stress_wrong = 11
        order = 8
        esc_stress = 8
        patience, drain, snap = 18, 1.0, 12
    else:
        ring = "Hello. The finance printer has been sitting on one job since yesterday. The panel says ready, and nothing comes out."
        name_bad = "I don't think so. The ticket should have my name on the requestor line."
        name_ok = "Yes, that's me. Appreciate you checking."
        greet_ok = "Good morning to you too. Ready when you are."
        greet_bad = "That's a chilly way to start. I'll assume the coffee hasn't landed yet."
        diag_ok = "A stuck job at the head of the queue. I can see it blinking, so that tracks."
        diag_bad = "The printer is on, and the next tray over works. I don't think the unit is dead."
        success = "Test page is in my hand. Queue is moving. Thank you."
        esc = "If tier two has to walk down, all right. I'll leave the job as it is."
        ack = "Thanks. I'll tell the floor not to jam it with five copies of the same PDF."
        mid = "Sounds good. I'll reprint the one-pager and get out of your queue."
        curt = "Understood. I'll let you go."
        hold = "Still here. No rush, but the queue is not getting shorter."
        stress_wrong = 8
        order = 6
        esc_stress = 6
        patience, drain, snap = 26, 0.7, 8
    return {
        "ring": {"caption": "*ring ring* — Floor 2 inbound", "intro": ring, "line_id": "ring_intro"},
        "name_check": {
            "hint": "Caller name is on the ticket. Type it exactly. Spelling counts.",
            "wrong_reply": name_bad,
            "wrong_line_id": "name_wrong",
            "correct_reply": name_ok,
            "correct_line_id": "name_correct",
            "max_attempts": 2,
            "stress_wrong": stress_wrong,
        },
        "greet": {
            "hint": "Type your greeting. QA scores a hello plus an offer to help.",
            "ack_good": greet_ok,
            "ack_good_line_id": "greet_ack",
            "ack_bad": greet_bad,
            "ack_bad_line_id": "greet_bad",
        },
        "diagnose": {
            "prompt": "The panel says ready, but nothing prints. The KB blames a stuck job, not a dead printer. What do you tell them?",
            "choices": [
                {
                    "id": "queue",
                    "text": "A stuck job is blocking the queue. The hardware is fine.",
                    "correct": True,
                    "reply": diag_ok,
                    "line_id": "diagnose_queue",
                    "stress": 0,
                },
                {
                    "id": "hardware",
                    "text": "The printer is dead. Put in a facilities replace request and end the call.",
                    "correct": False,
                    "reply": diag_bad,
                    "line_id": "diagnose_hardware",
                    "stress": stress_wrong,
                },
            ],
        },
        "resolve": {
            "prompt": "KB order matters. Don't power-cycle the floor to look busy.",
            "steps": [
                {"id": "queue_name", "text": "Confirm the queue name printed on the ticket."},
                {"id": "cancel", "text": "Cancel the stuck job at the head of the queue."},
                {"id": "test", "text": "Print a one-page test while the caller watches."},
            ],
            "wrong_order_stress": order,
            "success_reply": success,
            "success_line_id": "resolve_success",
        },
        "escalate": {
            "label": "Escalate to Tier 2",
            "correct": False,
            "reply": esc,
            "line_id": "escalate",
            "stress": esc_stress,
        },
        "close": {
            "prompt": "Close the call. The sentence you pick is your tone score.",
            "choices": close_choices(ack, mid, curt),
        },
        "hold": {
            "line_id": "hold_warn",
            "text": hold,
            "patience": patience,
            "drain": drain,
            "snap_stress": snap,
        },
    }


def script_vpn(angry: bool) -> dict:
    if angry:
        ring = "Your VPN has kicked me off four times in one hour. I am in a customer meeting and the slide deck is on the share. Fix it."
        name_bad = "Wrong name. Read the ticket. I don't have time to coach you."
        name_ok = "Yes. That's the name. Can we move."
        greet_ok = "Fine. Hi. Now the VPN."
        greet_bad = "Don't take that tone with me. I am the one locked out of a meeting."
        diag_ok = "Old profile. Sure. Somebody imaged this laptop like it was 2019. Typical."
        diag_bad = "It is not my password. I am logged into everything else. Do not make me reset it."
        success = "It's up. It had better stay up. I'm going back to the meeting."
        esc = "Escalating? I already escalated by calling you. Unbelievable. Do it."
        ack = "Good. Note the ticket so I don't have to repeat this tomorrow."
        mid = "Fine. If it drops again I'm calling your lead, not the queue."
        curt = "Yeah. We're done."
        hold = "I have been on hold long enough. Pick up."
        stress_wrong = 15
        order = 10
        esc_stress = 10
        patience, drain, snap = 14, 1.3, 16
        prompt = "Wi-Fi is up. The tunnel dies when they open the share. KB says stale VPN profile, not a password reset."
    else:
        ring = "Hi. I'm at the satellite office and the VPN drops every time I open the shared drive. Wi-Fi itself looks fine."
        name_bad = "Not quite. Check the spelling on the requestor."
        name_ok = "That's me. Thanks for pulling the right ticket."
        greet_ok = "Hello. Glad I reached the desk."
        greet_bad = "I can call back if this is a bad time. The VPN won't fix itself, though."
        diag_ok = "The VPN profile. I did clone it from a laptop we retired. That might be the whole story."
        diag_bad = "I can sign into the portal in a browser. It's specifically the tunnel that dies."
        success = "Tunnel is up. Shared drive just enumerated. We're good."
        esc = "If network engineering wants it, I'll keep the error text on screen."
        ack = "Thanks. I'll forget the old profile so I don't helpfully reimport it."
        mid = "Appreciate it. I'll save the new profile and get back to the share."
        curt = "All right. I'll ping the drive once more and get back to work."
        hold = "Checking in. Still on the line."
        stress_wrong = 8
        order = 6
        esc_stress = 6
        patience, drain, snap = 26, 0.7, 8
        prompt = "Wi-Fi works. The VPN drops when the share opens. KB says a stale profile, not their password."
    return {
        "ring": {"caption": "*ring ring* — Floor 2 inbound", "intro": ring, "line_id": "ring_intro"},
        "name_check": {
            "hint": "Caller name is on the ticket. Type it exactly. Spelling counts.",
            "wrong_reply": name_bad,
            "wrong_line_id": "name_wrong",
            "correct_reply": name_ok,
            "correct_line_id": "name_correct",
            "max_attempts": 2,
            "stress_wrong": stress_wrong,
        },
        "greet": {
            "hint": "Type your greeting. QA scores a hello plus an offer to help.",
            "ack_good": greet_ok,
            "ack_good_line_id": "greet_ack",
            "ack_bad": greet_bad,
            "ack_bad_line_id": "greet_bad",
        },
        "diagnose": {
            "prompt": prompt,
            "choices": [
                {
                    "id": "profile",
                    "text": "Stale VPN profile cloned from an old image. Forget it and use the current one.",
                    "correct": True,
                    "reply": diag_ok,
                    "line_id": "diagnose_profile",
                    "stress": 0,
                },
                {
                    "id": "password",
                    "text": "Their password is wrong. Reset it and have them retry the old profile.",
                    "correct": False,
                    "reply": diag_bad,
                    "line_id": "diagnose_password",
                    "stress": stress_wrong,
                },
            ],
        },
        "resolve": {
            "prompt": "KB order: identify the profile, replace it, prove the share opens. Escalating skips the fix.",
            "steps": [
                {"id": "confirm", "text": "Confirm the profile name on the ticket, not whichever one autoconnected."},
                {"id": "forget", "text": "Forget the stale profile and import the current Northwave VPN profile."},
                {"id": "share", "text": "Reconnect and have them open the shared drive once."},
            ],
            "wrong_order_stress": order,
            "success_reply": success,
            "success_line_id": "resolve_success",
        },
        "escalate": {
            "label": "Escalate to Tier 2",
            "correct": False,
            "reply": esc,
            "line_id": "escalate",
            "stress": esc_stress,
        },
        "close": {
            "prompt": "Close the call. The sentence you pick is your tone score.",
            "choices": close_choices(ack, mid, curt),
        },
        "hold": {
            "line_id": "hold_warn",
            "text": hold,
            "patience": patience,
            "drain": drain,
            "snap_stress": snap,
        },
    }


def script_software(anxious: bool) -> dict:
    if anxious:
        ring = "Hi, I put in a request for the design tool and then I downloaded something from a forum to save you time. The browser is now warning me."
        name_bad = "No, that's someone else. Do you have my ticket? Please say you have my ticket."
        name_ok = "Yes, that's me. Please tell me I didn't install a virus. I closed it. I think."
        greet_ok = "Thank you. A script would have been scarier right now."
        greet_bad = "I know I messed up. You don't have to sound like that."
        diag_ok = "So the forum installer is the problem, not the license. I was afraid of that."
        diag_bad = "My manager already approved the real license. The ticket says so. The forum thing was extra."
        success = "Official app is open. The weird installer is gone. I'm going to pretend this morning didn't happen."
        esc = "Security review. Okay. I won't touch the forum file. I will sit on my hands."
        ack = "Thank you. Next time I'll wait for the software center. You can write that on the ticket in bold."
        mid = "Got it. I won't rerun the download. You can put that in the ticket twice."
        curt = "Understood. I'll just not click things. Starting now."
        hold = "Are you still there? The browser warning popped back up and I didn't touch it. I didn't."
        stress_wrong = 11
        order = 8
        esc_stress = 8
        patience, drain, snap = 18, 1.0, 12
        prompt = "An approved design-suite ticket, plus a forum installer they already ran. KB says remove the unapproved package and deploy from Software Center."
        wrong_text = "The license server is down. Tell them to keep the forum build until procurement replies."
    else:
        ring = "Hello. I need the licensed design suite installed. The request is approved. I'd rather not grab a random build off the internet."
        name_bad = "That's not the name on the approval. Let's start over."
        name_ok = "Correct. Thanks for confirming before you push anything."
        greet_ok = "Good morning. I have the ticket number if you need it."
        greet_bad = "I'll stay polite if you will. The request is already approved."
        diag_ok = "Software Center, approved package. That's the one."
        diag_bad = "I didn't download anything. Please don't aim this at a problem I don't have."
        success = "It launched and signed in with my work account. Exactly what I needed."
        esc = "If packaging has to bless it first, I'll wait for the proper queue."
        ack = "Thanks. I'll send the approval link to the next person before they get creative."
        mid = "Perfect. I'll confirm the version in Software Center and leave you to the queue."
        curt = "Fine. Have a good one."
        hold = "Still on the line. Take the time you need."
        stress_wrong = 8
        order = 6
        esc_stress = 6
        patience, drain, snap = 26, 0.7, 8
        prompt = "Approved install, nothing downloaded yet. KB says push the catalog package. A forum build is the wrong call."
        wrong_text = "Have them download the same app from a forum mirror so you can skip the catalog."
    return {
        "ring": {"caption": "*ring ring* — Floor 2 inbound", "intro": ring, "line_id": "ring_intro"},
        "name_check": {
            "hint": "Caller name is on the ticket. Type it exactly. Spelling counts.",
            "wrong_reply": name_bad,
            "wrong_line_id": "name_wrong",
            "correct_reply": name_ok,
            "correct_line_id": "name_correct",
            "max_attempts": 2,
            "stress_wrong": stress_wrong,
        },
        "greet": {
            "hint": "Type your greeting. QA scores a hello plus an offer to help.",
            "ack_good": greet_ok,
            "ack_good_line_id": "greet_ack",
            "ack_bad": greet_bad,
            "ack_bad_line_id": "greet_bad",
        },
        "diagnose": {
            "prompt": prompt,
            "choices": [
                {
                    "id": "catalog",
                    "text": "Deploy the approved Software Center package. Remove any unapproved installer first.",
                    "correct": True,
                    "reply": diag_ok,
                    "line_id": "diagnose_catalog",
                    "stress": 0,
                },
                {
                    "id": "forum",
                    "text": wrong_text,
                    "correct": False,
                    "reply": diag_bad,
                    "line_id": "diagnose_forum",
                    "stress": stress_wrong,
                },
            ],
        },
        "resolve": {
            "prompt": "KB order. Do not skip the removal step if a stray installer exists.",
            "steps": [
                {"id": "approval", "text": "Confirm the ticket shows an approved license for the design suite."},
                {"id": "remove", "text": "Remove any unapproved installer or leftover setup file."},
                {"id": "push", "text": "Push the Software Center package and watch it launch signed in."},
            ],
            "wrong_order_stress": order,
            "success_reply": success,
            "success_line_id": "resolve_success",
        },
        "escalate": {
            "label": "Escalate to Tier 2",
            "correct": False,
            "reply": esc,
            "line_id": "escalate",
            "stress": esc_stress,
        },
        "close": {
            "prompt": "Close the call. The sentence you pick is your tone score.",
            "choices": close_choices(ack, mid, curt),
        },
        "hold": {
            "line_id": "hold_warn",
            "text": hold,
            "patience": patience,
            "drain": drain,
            "snap_stress": snap,
        },
    }


def script_outage() -> dict:
    return {
        "ring": {
            "caption": "*ring ring* — Floor 2 inbound",
            "intro": "Nothing works. Mail, VPN, the share, the badge app. I have a staff meeting in six minutes and I am not interested in a password reset.",
            "line_id": "ring_intro",
        },
        "name_check": {
            "hint": "Caller name is on the ticket. Type it exactly. Spelling counts.",
            "wrong_reply": "That is not my name. If you cannot read a ticket, put your lead on.",
            "wrong_line_id": "name_wrong",
            "correct_reply": "Yes. Now tell me you can see this is not one laptop.",
            "correct_line_id": "name_correct",
            "max_attempts": 2,
            "stress_wrong": 16,
        },
        "greet": {
            "hint": "Type your greeting. QA scores a hello plus an offer to help.",
            "ack_good": "Hello. Good. Talk to me like this is an incident, because it is.",
            "ack_good_line_id": "greet_ack",
            "ack_bad": "Fix the attitude or transfer me. Half the floor is dead in the water.",
            "ack_bad_line_id": "greet_bad",
        },
        "diagnose": {
            "prompt": "Mail, VPN, share, and badge apps are dead, and they say other people are down too. The KB calls that an incident, not a sick laptop.",
            "choices": [
                {
                    "id": "outage",
                    "text": "Building-wide outage. More than one system and more than one person.",
                    "correct": True,
                    "reply": "Yes. Building-wide. I checked with two other managers before I called. This is not my PC.",
                    "line_id": "diagnose_outage",
                    "stress": 0,
                },
                {
                    "id": "reimage",
                    "text": "Local profile corruption. Schedule a reimage and reset their password.",
                    "correct": False,
                    "reply": "You will not reimage my machine in the middle of a floor outage. Absolutely not.",
                    "line_id": "diagnose_reimage",
                    "stress": 16,
                },
            ],
        },
        "resolve": {
            "prompt": "The KB close is Escalate as SEV-2. The steps below are a local-fix trap. Finishing them fails the ticket.",
            "steps": [
                {"id": "pw", "text": "Reset only this caller's password."},
                {"id": "reimage", "text": "Start a network reimage of their laptop."},
                {"id": "vpn", "text": "Toggle just their VPN profile and ask them to try again."},
            ],
            "wrong_order_stress": 12,
            "trap_stress": 12,
            "success_reply": "I followed your local steps. Nothing changed, because the building is down.",
            "success_line_id": "resolve_wrong",
            "failure_reply": "I followed your local steps. Nothing changed, because the building is down.",
            "failure_line_id": "resolve_wrong",
        },
        "escalate": {
            "label": "Escalate as SEV-2",
            "correct": True,
            "reply": "SEV-2. Good. Tell the bridge the floor cannot work. Page me when mail actually sends.",
            "line_id": "escalate",
            "stress": 0,
        },
        "close": {
            "prompt": "Close the call. The sentence you pick is your tone score.",
            "choices": close_choices(
                "Fine. We'll work from phones until the bridge clears it. Note that I called it in.",
                "All right. Keep the ticket updated. I don't want to discover the status from the hallway.",
                "We'd better not be having this conversation twice.",
            ),
        },
        "hold": {
            "line_id": "hold_warn",
            "text": "I do not sit on hold during an outage. Pick up the line.",
            "patience": 12,
            "drain": 1.55,
            "snap_stress": 16,
        },
    }


def pacing(personality: str) -> dict:
    if personality == "calm":
        return {"stress_passive": 0.035, "overtime_stress": 0.28, "target_seconds": 90, "difficulty": "easy"}
    if personality == "anxious":
        return {"stress_passive": 0.09, "overtime_stress": 0.4, "target_seconds": 80, "difficulty": "medium"}
    return {"stress_passive": 0.2, "overtime_stress": 0.65, "target_seconds": 72, "difficulty": "hard"}


def assemble(identity: dict, personality: str, call_type: str, voice_dir: str, script: dict, sop: dict) -> dict:
    pace = pacing(personality)
    if identity.get("target_seconds"):
        pace["target_seconds"] = identity["target_seconds"]
    if identity.get("difficulty"):
        pace["difficulty"] = identity["difficulty"]
    if personality == "angry" and call_type == "outage":
        pace["stress_passive"] = 0.24
        pace["overtime_stress"] = 0.7
        pace["target_seconds"] = identity.get("target_seconds", 80)
        pace["difficulty"] = "hard"
    call = {
        "schema": 1,
        "id": identity["id"],
        "call_type": call_type,
        "title": identity["title"],
        "ticket_id": identity["ticket_id"],
        "caller_name": identity["caller_name"],
        "caller_id": identity["caller_id"],
        "department": identity["department"],
        "subject": identity["subject"],
        "difficulty": pace["difficulty"],
        "target_seconds": pace["target_seconds"],
        "personality": personality,
        "mood": identity.get("mood", personality),
        "voice": "AI",
        "voice_dir": voice_dir,
        "stress_passive": pace["stress_passive"],
        "overtime_stress": pace["overtime_stress"],
        "sop": sop,
        "grade_roast": roasts("angry" if personality == "angry" else personality),
    }
    for key in ("ring", "name_check", "greet", "diagnose", "resolve", "escalate", "close", "hold"):
        call[key] = script[key]
    return call


def sop_password_mfa() -> dict:
    return {
        "kb_id": "NW-KB-ID-04",
        "title": "Password reset / stale MFA",
        "lines": [
            "Verify the caller against the ticket before you touch the directory.",
            "Root cause to pick: stale MFA after a self-service reset, not a broken keyboard.",
            "Then, in order:",
            "1. Force a controlled password reset in Northwave AD.",
            "2. Register the authenticator that is actually on their phone.",
            "3. Watch them sign in to mail and the portal.",
        ],
        "warn": "Escalating to tier 2 leaves the lockout in place and tanks the grade.",
    }


def sop_password_lock() -> dict:
    return {
        "kb_id": "NW-KB-ID-07",
        "title": "Locked account after retries",
        "lines": [
            "Verify the name on the ticket.",
            "Root cause to pick: directory lockout from repeated tries. Caps Lock is the trap.",
            "Then, in order:",
            "1. Clear the lockout. Do not set a random password first.",
            "2. Issue a one-time password that must change at next sign-in.",
            "3. Watch them open mail before you close.",
        ],
        "warn": "Escalating burns their client call. Fix it at the desk.",
    }


def sop_printer(queue: str) -> dict:
    return {
        "kb_id": "NW-KB-PRN-02",
        "title": f"Printer queue {queue}",
        "lines": [
            "The panel saying Ready does not mean the queue is healthy.",
            "Root cause to pick: a stuck job at the head of the queue, not dead hardware.",
            "Then, in order:",
            f"1. Confirm the queue name on the ticket ({queue}).",
            "2. Cancel the stuck job. Do not power-cycle the floor first.",
            "3. Print a one-page test while the caller watches.",
        ],
        "warn": "A facilities replace request is the wrong close. Escalating also skips the fix.",
    }


def sop_vpn(profile: str) -> dict:
    return {
        "kb_id": "NW-KB-NET-03",
        "title": "VPN drops, Wi-Fi is fine",
        "lines": [
            "If a browser can reach the portal, it is not their password.",
            "Root cause to pick: a stale VPN profile, often cloned from an old image.",
            "Then, in order:",
            f"1. Confirm the profile on the ticket ({profile}), not the autoconnected one.",
            "2. Forget the stale profile and import the current Northwave profile.",
            "3. Reconnect and have them open the shared drive once.",
        ],
        "warn": "Resetting the password and keeping the old profile makes the next call worse.",
    }


def sop_software(messy: bool) -> dict:
    extra = " They already ran a forum installer. Remove it." if messy else " Nothing has been downloaded yet. Keep it that way."
    return {
        "kb_id": "NW-KB-SW-05",
        "title": "Approved software install",
        "lines": [
            "Only Software Center packages with an approved ticket." + extra,
            "Root cause to pick: catalog install. A forum build is never the fix.",
            "Then, in order:",
            "1. Confirm the license approval on the ticket.",
            "2. Remove any unapproved installer or leftover setup.",
            "3. Push the Software Center package and watch a signed-in launch.",
        ],
        "warn": "Telling them to keep a forum executable fails the ticket even if the app opens.",
    }


def sop_outage() -> dict:
    return {
        "kb_id": "NW-KB-INC-01",
        "title": "Nothing works — incident",
        "lines": [
            "Mail, VPN, share, and badge apps down for more than one person is an incident.",
            "Root cause to pick: building-wide outage. Not a corrupt local profile.",
            "Close: Escalate as SEV-2 and tell them the bridge owns it.",
            "Do not reset one password, reimage one laptop, or toggle one VPN.",
            "Those three local steps are on screen as a trap. Finishing them fails the close.",
        ],
        "warn": "The Escalate as SEV-2 button is the SOP. The checklist under it is how this call goes wrong.",
    }


def dump(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def walk_lines(call: dict) -> list[dict]:
    personality = str(call.get("personality", ""))
    call_type = str(call.get("call_type", ""))
    voice_dir = str(call.get("voice_dir") or call.get("id"))
    voice = PERSONALITY_VOICE.get(personality, PERSONALITY_VOICE["calm"])
    found: list[dict] = []

    def add(line_id: str, text: str) -> None:
        if not line_id or not text:
            return
        mood = MOOD_BY_ID.get(line_id, "reacting" if line_id.startswith("diagnose_") else "neutral")
        found.append(
            {
                "id": line_id,
                "personality": personality,
                "call_type": call_type,
                "mood": mood,
                "voice_dir": voice_dir,
                "text": text,
                "espeak_voice": voice["espeak_voice"],
                "espeak_speed": voice["espeak_speed"],
                "file": f"audio/calls/{voice_dir}/{line_id}.ogg",
            }
        )

    ring = call.get("ring") or {}
    add(str(ring.get("line_id", "")), str(ring.get("intro", "")))
    nc = call.get("name_check") or {}
    add(str(nc.get("correct_line_id", "")), str(nc.get("correct_reply", "")))
    add(str(nc.get("wrong_line_id", "")), str(nc.get("wrong_reply", "")))
    greet = call.get("greet") or {}
    add(str(greet.get("ack_good_line_id", "")), str(greet.get("ack_good", "")))
    add(str(greet.get("ack_bad_line_id", "")), str(greet.get("ack_bad", "")))
    for choice in (call.get("diagnose") or {}).get("choices") or []:
        if isinstance(choice, dict):
            add(str(choice.get("line_id", "")), str(choice.get("reply", "")))
    res = call.get("resolve") or {}
    add(str(res.get("success_line_id", "")), str(res.get("success_reply", "")))
    add(str(res.get("failure_line_id", "")), str(res.get("failure_reply", "")))
    add(str(res.get("partial_line_id", "")), str(res.get("partial_reply", "")))
    esc = call.get("escalate") or {}
    add(str(esc.get("line_id", "")), str(esc.get("reply", "")))
    for choice in (call.get("close") or {}).get("choices") or []:
        if isinstance(choice, dict):
            add(str(choice.get("line_id", "")), str(choice.get("reply", "")))
    hold = call.get("hold") or {}
    add(str(hold.get("line_id", "")), str(hold.get("text", "")))
    return found


def patch_morgan(existing: dict) -> dict:
    existing["schema"] = 1
    existing["call_type"] = "password_reset"
    existing["caller_id"] = "morgan_ellery"
    existing["personality"] = "calm"
    existing["mood"] = "dry"
    existing["stress_passive"] = 0.035
    existing["overtime_stress"] = 0.28
    existing["voice_dir"] = existing.get("voice_dir") or "password_purge"
    existing["sop"] = sop_password_mfa()
    existing["greet"] = {
        "hint": "Type your greeting. QA scores a hello plus an offer to help.",
        "ack_good": "Oh good, a person with a script. Hi.",
        "ack_good_line_id": "greet_ack",
        "ack_bad": "Yikes. Marketing is used to bad vibes, but that was a choice.",
        "ack_bad_line_id": "greet_bad",
    }
    existing["escalate"] = {
        "label": "Escalate to Tier 2",
        "correct": False,
        "reply": "Tier two? I can wait if you leave me the ticket number. The portal still hates me, though.",
        "line_id": "escalate",
        "stress": 6,
    }
    existing["close"] = {
        "prompt": "Close the call. The sentence you pick is your tone score.",
        "choices": close_choices(
            "Thanks. I'll try not to delete the authenticator app again. No promises.",
            "Appreciate it. I'll slack the team that mail is back.",
            "Cool. Bye. I'll go tell Marketing we still have jobs.",
        ),
    }
    existing["hold"] = {
        "line_id": "hold_warn",
        "text": "Hello? The hold music is a jazz cover of our hold music. I'm spiraling.",
        "patience": 26,
        "drain": 0.7,
        "snap_stress": 8,
    }
    roasts_m = existing.get("grade_roast") or {}
    roasts_m["S"] = "Lead: Textbook desk work. Morgan might send a fruit basket, or a Slack react. Same thing."
    existing["grade_roast"] = roasts_m
    # Original diagnose / resolve / ring / name lines stay so shipped ogg still matches.
    return existing


def main() -> None:
    morgan_path = CALLS / "password_purge.json"
    morgan = patch_morgan(json.loads(morgan_path.read_text(encoding="utf-8")))
    calls = [
        morgan,
        assemble(
            {
                "id": "password_priya",
                "title": "Locked Account",
                "ticket_id": "NW-10510",
                "caller_name": "Priya Raman",
                "caller_id": "priya_raman",
                "department": "Sales",
                "subject": "Account locked after too many password tries",
                "mood": "worried",
            },
            "anxious",
            "password_reset",
            "anxious/password_reset",
            script_password_anxious(),
            sop_password_lock(),
        ),
        assemble(
            {
                "id": "printer_sam",
                "title": "Stuck Queue",
                "ticket_id": "NW-11014",
                "caller_name": "Sam Okonkwo",
                "caller_id": "sam_okonkwo",
                "department": "Finance",
                "subject": "Finance printer ready, queue frozen",
                "mood": "patient",
            },
            "calm",
            "printer",
            "calm/printer",
            script_printer(False),
            sop_printer("FIN-2F"),
        ),
        assemble(
            {
                "id": "printer_jordan",
                "title": "Printer Panic",
                "ticket_id": "NW-11021",
                "caller_name": "Jordan Hale",
                "caller_id": "jordan_hale",
                "department": "People Ops",
                "subject": "Close packet stuck on the people-ops printer",
                "mood": "flustered",
            },
            "anxious",
            "printer",
            "anxious/printer",
            script_printer(True),
            sop_printer("POP-2E"),
        ),
        assemble(
            {
                "id": "vpn_alex",
                "title": "VPN Drop",
                "ticket_id": "NW-12108",
                "caller_name": "Alex Nguyen",
                "caller_id": "alex_nguyen",
                "department": "Field Engineering",
                "subject": "VPN dies when the shared drive opens",
                "mood": "steady",
            },
            "calm",
            "vpn",
            "calm/vpn",
            script_vpn(False),
            sop_vpn("Northwave-Field"),
        ),
        assemble(
            {
                "id": "vpn_riley",
                "title": "VPN, Now",
                "ticket_id": "NW-12133",
                "caller_name": "Riley Cho",
                "caller_id": "riley_cho",
                "department": "Customer Success",
                "subject": "VPN kicked them out of a live customer meeting",
                "mood": "impatient",
            },
            "angry",
            "vpn",
            "angry/vpn",
            script_vpn(True),
            sop_vpn("Northwave-CS"),
        ),
        assemble(
            {
                "id": "software_casey",
                "title": "Unapproved Installer",
                "ticket_id": "NW-13044",
                "caller_name": "Casey Brooks",
                "caller_id": "casey_brooks",
                "department": "Design",
                "subject": "Forum installer plus an approved design-suite request",
                "mood": "panicked",
            },
            "anxious",
            "software",
            "anxious/software",
            script_software(True),
            sop_software(True),
        ),
        assemble(
            {
                "id": "software_devon",
                "title": "Software Center",
                "ticket_id": "NW-13058",
                "caller_name": "Devon Park",
                "caller_id": "devon_park",
                "department": "Design",
                "subject": "Approved design suite, please use the catalog",
                "mood": "precise",
            },
            "calm",
            "software",
            "calm/software",
            script_software(False),
            sop_software(False),
        ),
        assemble(
            {
                "id": "outage_harper",
                "title": "Nothing Works",
                "ticket_id": "NW-14002",
                "caller_name": "Harper Quinn",
                "caller_id": "harper_quinn",
                "department": "Floor Operations",
                "subject": "Mail, VPN, share, and badge apps are all down",
                "mood": "furious",
                "target_seconds": 80,
            },
            "angry",
            "outage",
            "angry/outage",
            script_outage(),
            sop_outage(),
        ),
        assemble(
            {
                "id": "outage_quinn",
                "title": "Floor Down",
                "ticket_id": "NW-14017",
                "caller_name": "Quinn Vasquez",
                "caller_id": "quinn_vasquez",
                "department": "Regional Office",
                "subject": "Regional floor has the same full outage",
                "mood": "furious",
                "target_seconds": 80,
            },
            "angry",
            "outage",
            "angry/outage",
            script_outage(),
            sop_outage(),
        ),
    ]

    seen: dict[tuple[str, str], str] = {}
    manifest_lines: list[dict] = []
    for call in calls:
        dump(CALLS / f"{call['id']}.json", call)
        for line in walk_lines(call):
            key = (line["voice_dir"], line["id"])
            prior = seen.get(key)
            if prior is not None and prior != line["text"]:
                raise SystemExit(f"Voice drift for {key[0]}:{key[1]}")
            if prior is None:
                seen[key] = line["text"]
                manifest_lines.append(line)

    types: dict[str, int] = {}
    for call in calls:
        types[call["call_type"]] = types.get(call["call_type"], 0) + 1
    for name, count in types.items():
        if count < 2:
            raise SystemExit(f"{name} has {count} variants")

    manifest = {
        "version": 1,
        "note": (
            "Placeholder voice map for Service Desk. Drop OGG, WAV, or MP3 at file "
            "and the desk plays it through CallVoice. Captions use text. "
            "Clips may be espeak stand-ins until real VO is baked. "
            "Same personality + call_type shares one folder so variants scale without new audio. "
            "password_purge keeps its original folder because those lines name Morgan."
        ),
        "personalities": {
            "calm": {"label": "Calm", **PERSONALITY_VOICE["calm"]},
            "anxious": {"label": "Anxious", **PERSONALITY_VOICE["anxious"]},
            "angry": {"label": "Angry", **PERSONALITY_VOICE["angry"]},
        },
        "call_types": [
            "password_reset",
            "printer",
            "vpn",
            "software",
            "outage",
        ],
        "lines": manifest_lines,
    }
    dump(MANIFEST, manifest)

    monday = [
        "res://data/calls/password_purge.json",
        "res://data/calls/printer_sam.json",
        "res://data/calls/printer_jordan.json",
        "res://data/calls/vpn_alex.json",
        "res://data/calls/software_casey.json",
        "res://data/calls/password_priya.json",
        "res://data/calls/vpn_riley.json",
        "res://data/calls/outage_harper.json",
    ]
    bench = [
        "res://data/calls/software_devon.json",
        "res://data/calls/outage_quinn.json",
    ]
    dump(
        ROOT / "data" / "shift_monday.json",
        {
            "id": "monday",
            "label": "Monday",
            "floor": "Northwave Corp — Floor 2",
            "base_pay": 186,
            "retirement_goal": 3000000,
            "start_stress": 16,
            "calls": monday,
            "bench": bench,
            "bench_note": "Authored variants not in Monday's queue. Add their paths to calls to put them on the headset.",
        },
    )
    print(f"Wrote {len(calls)} calls, {len(manifest_lines)} voice lines, Monday queue {len(monday)}")
    # Intake, patience, caller-id fields, and Tuesday live in week_content so a
    # regen of the Monday scripts does not strip them.
    import week_content
    week_content.apply()


if __name__ == "__main__":
    main()
