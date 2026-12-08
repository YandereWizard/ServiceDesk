#!/usr/bin/env python3
"""Add intake, patience, caller-id fields, and the Tuesday queue.

Run after tools/build_day_content.py, or on its own. Idempotent.
Spoken lines are keyed by voice_dir so callers who share a folder stay locked
to one clip. Harper and Quinn share angry/outage, including the new lines.
"""

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CALLS = ROOT / "data" / "calls"
MANIFEST = ROOT / "data" / "voice" / "manifest.json"

PERSONALITY_VOICE = {
    "calm": {"espeak_voice": "en-us+f3", "espeak_speed": 148},
    "anxious": {"espeak_voice": "en-us+f4", "espeak_speed": 176},
    "angry": {"espeak_voice": "en-us+m3", "espeak_speed": 138},
}

PROMPTS = [
    ("device", "What device are you on?", ["device", "computer", "laptop", "phone", "pc", "machine", "desktop", "handset"]),
    ("error", "What error do you see?", ["error", "message", "code", "screen", "say", "says", "see", "flash", "prompt"]),
    ("when", "When did it start?", ["when", "start", "started", "began", "since", "long", "ago", "morning"]),
    ("changed", "Has anything changed recently?", ["change", "changed", "recent", "recently", "update", "new", "install", "installed"]),
    ("others", "Is anyone else affected?", ["anyone", "else", "others", "everybody", "everyone", "team", "floor", "affected", "people"]),
]

VAGUE = {
    "mfa_stale": "Something about the sign-in prompt",
    "keyboard": "Something about the keyboard",
    "lockout": "The directory might be blocking them",
    "caps": "A typing or keyboard issue",
    "queue": "Something in the print queue",
    "hardware": "Something wrong with the printer itself",
    "profile": "Something about the VPN profile",
    "password": "Something about their password",
    "catalog": "Something about the approved catalog",
    "forum": "Something they installed themselves",
    "outage": "More than one system, more than one person",
    "reimage": "Just this one computer",
}


def dump(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def questions(pack: dict, irrelevant: str) -> list[dict]:
    rows = []
    for qid, prompt, keywords in PROMPTS:
        answer, clue = pack[qid]
        relevant = qid != irrelevant
        rows.append(
            {
                "id": qid,
                "prompt": prompt,
                "keywords": keywords,
                "relevant": relevant,
                "answer": answer,
                "line_id": f"q_{qid}",
                "clue": clue if relevant else "",
                "patience_cost": 0 if relevant else 12,
            }
        )
    return rows


def impatience(a: str, b: str, c: str) -> list[dict]:
    return [
        {"at": 0.62, "line_id": "impatient_1", "text": a},
        {"at": 0.38, "line_id": "impatient_2", "text": b},
        {"at": 0.16, "line_id": "impatient_3", "text": c},
    ]


# answer, clue. Irrelevant id is separate. Clue for the irrelevant row is dropped.
INTAKE: dict[str, tuple[dict, str]] = {
    "password_purge": (
        {
            "device": (
                "A Windows laptop, plus the phone that used to have the authenticator. I deleted that app.",
                "Laptop is fine. The authenticator app is gone from the phone.",
            ),
            "error": (
                "The portal takes the new password, then asks for a six-digit code from an app I do not have.",
                "Password is accepted. The block is an MFA code from a missing app.",
            ),
            "when": (
                "It started the minute I finished the self-service reset this morning.",
                "Began immediately after a self-service password reset.",
            ),
            "changed": (
                "I deleted the old authenticator years ago. The reset page said I was done.",
                "Old authenticator was removed. The directory still expects it.",
            ),
            "others": (
                "No. Just me. Marketing is not locked out as a group.",
                "",
            ),
        },
        "others",
    ),
    "anxious/password_reset": (
        {
            "device": (
                "My laptop. The same one I used yesterday. I am not on my phone.",
                "One laptop. Not a phone and not a new machine.",
            ),
            "error": (
                "It says the account is locked. It does not say the password is wrong anymore. I stopped trying.",
                "Message is an account lock, not a bad password and not Caps Lock.",
            ),
            "when": (
                "After I retyped the new password too many times. Maybe eight. I lost count.",
                "Started after repeated tries this morning.",
            ),
            "changed": (
                "I changed the password before the client call. Then the lockout banner replaced the password error.",
                "A password change, then retries, then a lockout banner.",
            ),
            "others": (
                "No, no, just me. Please don't tell me the whole team is locked. Is the whole team locked?",
                "",
            ),
        },
        "others",
    ),
    "calm/printer": (
        {
            "device": (
                "I'm calling from my laptop. I don't know why the model matters.",
                "",
            ),
            "error": (
                "No error on my screen. The job sits at the top of the queue and nothing comes out.",
                "No client error. One job is stuck at the head of the queue.",
            ),
            "when": (
                "Since the first invoice this morning. Everything after it is waiting behind that job.",
                "Started with the first job today. Later jobs are queued behind it.",
            ),
            "changed": (
                "Nothing on my side. Finance printed fine yesterday on the same queue.",
                "No local change. Same queue as yesterday.",
            ),
            "others": (
                "Yes. Two other people in finance are stuck behind the same job.",
                "Other people on this queue are stuck too. Not a single dead printer.",
            ),
        },
        "device",
    ),
    "anxious/printer": (
        {
            "device": (
                "My laptop. I already restarted it. I don't think the brand of laptop is the ticket.",
                "",
            ),
            "error": (
                "There is no error code. The document just sits there. I can see it in the queue and it will not move.",
                "Queue shows the job. No hardware fault code.",
            ),
            "when": (
                "It started with a poster an hour ago. Now three more jobs are stuck behind it.",
                "A stuck job, then more jobs piled up behind it.",
            ),
            "changed": (
                "I didn't change drivers. I just hit print. Yesterday this printer was fine.",
                "No driver change. Same printer as yesterday.",
            ),
            "others": (
                "The person next to me is stuck too. So it isn't only my file.",
                "A neighbor on the same queue is stuck. Points at the queue, not one PC.",
            ),
        },
        "device",
    ),
    "calm/vpn": (
        {
            "device": (
                "Company laptop on home Wi-Fi. The browser opens the portal. The VPN is the thing that drops.",
                "Browser reaches the portal, so the password and the link are fine.",
            ),
            "error": (
                "It connects, then dies the moment I open the shared drive. No password prompt.",
                "Drops when the share opens. Not a password challenge.",
            ),
            "when": (
                "Since I started today. The profile name looks older than the one on my ticket.",
                "Old-looking profile name. Failed from the first share open today.",
            ),
            "changed": (
                "IT reimaged a teammate last week and I copied their VPN shortcut. That may have been optimistic.",
                "Profile was copied from another machine. Likely stale.",
            ),
            "others": (
                "Just me. The rest of the field team is on the share.",
                "",
            ),
        },
        "others",
    ),
    "angry/vpn": (
        {
            "device": (
                "Laptop. Hotel Wi-Fi. The portal loads. Do not ask me to reboot the hotel.",
                "Portal loads. The path is up. The VPN profile is the suspect.",
            ),
            "error": (
                "It kicks me out when I open the customer folder. There is no password error. I am in a live meeting.",
                "Drop happens on the share, with no password error.",
            ),
            "when": (
                "The second I joined this meeting. The profile on this image is not the one my ticket names.",
                "Profile on the machine does not match the ticket.",
            ),
            "changed": (
                "This laptop was imaged from an old build. I did not ask for that. Fix the profile.",
                "Old image. Stale VPN profile, not a new password.",
            ),
            "others": (
                "No. The customer can hear me sighing. They are not on our VPN.",
                "",
            ),
        },
        "others",
    ),
    "anxious/software": (
        {
            "device": (
                "My design laptop. Windows. I already tried the installer twice.",
                "One Windows design laptop.",
            ),
            "error": (
                "The forum installer opened, then SmartScreen yelled, and the real app still isn't in the Start menu.",
                "An outside installer ran. The approved app is not installed.",
            ),
            "when": (
                "This morning, after the license ticket was approved and I got impatient.",
                "License is already approved. The failure is how it was installed.",
            ),
            "changed": (
                "I downloaded a build from a forum because Software Center was slow. I can delete it. Probably.",
                "Forum package is on the machine. Catalog copy was never pushed.",
            ),
            "others": (
                "No. Just me. Please don't make this a whole-team thing.",
                "",
            ),
        },
        "others",
    ),
    "calm/software": (
        {
            "device": (
                "Design laptop, Windows. I have not downloaded anything.",
                "Windows laptop. Nothing extra downloaded.",
            ),
            "error": (
                "There is no error. Software Center shows the suite as available, and I stopped there.",
                "Catalog already lists the suite. No failed installer.",
            ),
            "when": (
                "The approval landed this morning. I called before clicking anything else.",
                "Fresh approval. No side install yet.",
            ),
            "changed": (
                "Only the license approval. I did not run a forum build.",
                "No unofficial installer. Use the catalog.",
            ),
            "others": (
                "Just me. The rest of design is already on the suite.",
                "",
            ),
        },
        "others",
    ),
    "angry/outage": (
        {
            "device": (
                "Stop asking about my laptop. If you reimage one machine you will waste the only minutes we have.",
                "",
            ),
            "error": (
                "Mail will not send, the VPN dies, the share times out, and the badge app spins. No single error code.",
                "Mail, VPN, share, and badge apps failed together.",
            ),
            "when": (
                "About twenty minutes ago, all of it, at the same time.",
                "Simultaneous start. Not a slow one-PC failure.",
            ),
            "changed": (
                "Nothing on my side. I did not install, update, or reboot anything.",
                "No local change before the outage.",
            ),
            "others": (
                "Yes. Two other managers on this floor. This is not one computer.",
                "More than one person. Treat it as an incident, not a reimage.",
            ),
        },
        "device",
    ),
    "anxious/email": (
        {
            "device": (
                "My laptop, Outlook. Asking about the laptop is not going to send this mail.",
                "",
            ),
            "error": (
                "A banner says I do not have permission to send as the shared mailbox. The message sits in Drafts.",
                "Send As was denied for the shared mailbox. Password is not the banner.",
            ),
            "when": (
                "After Legal asked me to answer clients from the shared box this morning.",
                "Started when sending from the shared mailbox, not from her own address.",
            ),
            "changed": (
                "I was added to the mailbox yesterday. I can read it. I cannot send as it.",
                "Read access is new. Send As was never granted.",
            ),
            "others": (
                "The other attorney can send from it. I am the one who cannot.",
                "One person lacks Send As. The mailbox itself is fine.",
            ),
        },
        "device",
    ),
    "calm/printer_blank": (
        {
            "device": (
                "Windows laptop, queue FIN-2F. The printer wakes up. Pages come out blank.",
                "Right queue. Hardware wakes. Output is blank, not stuck.",
            ),
            "error": (
                "No jam light. A tray mismatch warning flashes, then a blank page.",
                "Tray mismatch warning, then blank paper. Not a mechanical jam.",
            ),
            "when": (
                "After facilities refilled the trays this morning.",
                "Began right after the trays were refilled.",
            ),
            "changed": (
                "Tray 2 was labels yesterday. Today it is plain letter, and the driver still asks for labels.",
                "Paper in the tray changed. The driver still expects the old stock.",
            ),
            "others": (
                "I didn't take a poll. I called about the pages I'm holding.",
                "",
            ),
        },
        "others",
    ),
    "calm/vpn_split": (
        {
            "device": (
                "The laptop is fine. Wi-Fi is fine. Please stop looking at the laptop and look at the tunnel.",
                "",
            ),
            "error": (
                "VPN says Connected. The finance share times out. The public portal still loads.",
                "Tunnel is up and the portal loads. Only the finance share dies.",
            ),
            "when": (
                "After this morning's profile update. Yesterday the share opened on the first try.",
                "Broke on today's profile push.",
            ),
            "changed": (
                "The new profile connected faster and then forgot the finance network. Ten dot four, if that helps.",
                "New profile is missing the finance VLAN. Not a password problem.",
            ),
            "others": (
                "Two people in accounting with the same updated profile. Everyone on the old profile is fine.",
                "Same new profile, same failure. Old profile still works.",
            ),
        },
        "device",
    ),
    "anxious/password_mobile": (
        {
            "device": (
                "The laptop signs in. The phone says the password is expired and then shows a stale company portal.",
                "Laptop password works. The phone is the broken client.",
            ),
            "error": (
                "On the phone: password expired, and under that a token error from last month's app.",
                "Phone shows an expired-password banner plus an old token error.",
            ),
            "when": (
                "Laptop was fine at nine. The phone failed after I updated the mail app at lunch.",
                "Started after a phone mail-app update. Laptop never broke.",
            ),
            "changed": (
                "I updated the phone app. It still has the old company profile cached underneath.",
                "New app, old cached profile. Conditional access wants a fresh token.",
            ),
            "others": (
                "No. Just my phone. Please don't lock the team because of my phone.",
                "",
            ),
        },
        "others",
    ),
    "anxious/software_bit": (
        {
            "device": (
                "Editing laptop. The shortcut on the desktop is the one that crashes. There is a second icon in the Start menu.",
                "Two icons. The desktop shortcut crashes. Another build may already be installed.",
            ),
            "error": (
                "The old app says a plugin failed to load, the 32-bit one. The installer earlier said success.",
                "Crash names a 32-bit plugin. Installer had already reported success.",
            ),
            "when": (
                "After I installed the catalog build and then launched the old desktop shortcut out of habit.",
                "Catalog install succeeded. The old shortcut is what they launched.",
            ),
            "changed": (
                "The new package installed beside the old one. I did not remove the old shortcut.",
                "64-bit catalog build is present. 32-bit leftover is still launching.",
            ),
            "others": (
                "Just me. I am the one who kept the old shortcut.",
                "",
            ),
        },
        "others",
    ),
    "calm/wifi": (
        {
            "device": (
                "A laptop. Same one I use in the rest of the building.",
                "",
            ),
            "error": (
                "The network list shows Northwave Guest, not Staff. Guest asks for a sponsor code and then drops.",
                "Room is advertising Guest, not the Staff SSID.",
            ),
            "when": (
                "After the controller push at ten. The hallway Staff network is still fine.",
                "Started after a controller push. Other rooms are fine.",
            ),
            "changed": (
                "Facilities said the access point in Cedar took a new profile and came back on the guest name.",
                "That AP fell back to the guest SSID.",
            ),
            "others": (
                "The whole conference room. People who walk to the hallway get on Staff immediately.",
                "Everyone in the room. Isolates the access point, not one laptop.",
            ),
        },
        "device",
    ),
    "angry/badge": (
        {
            "device": (
                "I am standing at an elevator, not at a computer. Do not ask me to reboot a laptop I am not holding.",
                "",
            ),
            "error": (
                "The reader flashes red twice. Security portal says the spare token was revoked this morning.",
                "Reader is red. The revoked token is the spare, and it is the one this badge is using.",
            ),
            "when": (
                "First badge tap of the day. The lobby turnstile worked an hour ago. This elevator does not.",
                "Lobby worked. Exec reader fails. Not a building-wide outage.",
            ),
            "changed": (
                "I reported a lost spare yesterday. Someone revoked it, and this badge was copied from that spare.",
                "Lost spare was revoked. Primary badge still carries the spare's certificate.",
            ),
            "others": (
                "No. Other people are getting on the elevator. It is my badge.",
                "One badge. Not the reader and not the whole floor.",
            ),
        },
        "device",
    ),
    "angry/fileshare": (
        {
            "device": (
                "Asking about the laptop is how this call gets longer. That is not what failed.",
                "",
            ),
            "error": (
                "The share times out. Mail sends. VPN stays up. This is not the building.",
                "Share down. Mail and VPN up. Not a full outage.",
            ),
            "when": (
                "Ten minutes ago. Printing still works. Only the file share died.",
                "Recent, and limited to the file share.",
            ),
            "changed": (
                "The storage page shows the file server failed over to the dead NIC. I can see the red interface.",
                "File server is on the failed NIC after a failover.",
            ),
            "others": (
                "Half this wing cannot open the share. They can all still send mail.",
                "Many people, one service. Do not call a building-wide SEV-2.",
            ),
        },
        "device",
    ),
}


IMPATIENCE = {
    "password_purge": impatience(
        "Still here. The portal is not getting more patient.",
        "Hello? I can hear the office. I cannot hear a fix.",
        "I am going to hang up and walk to the desk. That is not a compliment.",
    ),
    "anxious/password_reset": impatience(
        "Sorry, sorry, I just — the client call is soon and the line is very quiet.",
        "Are you still there? I keep refreshing the lock screen.",
        "I can't stay on this call. I'm going to hang up and I'm going to panic.",
    ),
    "calm/printer": impatience(
        "Take the time you need. The invoices cannot.",
        "Checking in. The queue has not moved.",
        "I'm going to hang up and carry the invoice upstairs.",
    ),
    "anxious/printer": impatience(
        "Hi, hi, just checking you didn't drop me.",
        "The queue is still frozen and I am not doing well about it.",
        "I have to hang up. The poster was due ten minutes ago.",
    ),
    "calm/vpn": impatience(
        "No rush beyond the share being unreachable.",
        "Still on the line. The drive letter is still spinning.",
        "I'll hang up and hotspot from my phone if this goes on.",
    ),
    "angry/vpn": impatience(
        "I am in a meeting. Silence is not a troubleshooting step.",
        "Pick a fix or transfer me. The customer is waiting.",
        "I'm hanging up. I'll tell them support went quiet.",
    ),
    "anxious/software": impatience(
        "Hello? I can uninstall the forum thing if you just say so.",
        "I'm still here. The Start menu is still empty.",
        "I'm hanging up before I download a second forum build.",
    ),
    "calm/software": impatience(
        "Still on the line. I haven't clicked anything new.",
        "Checking whether you need the license number again.",
        "I'll hang up and wait for Software Center if we've stalled.",
    ),
    "angry/outage": impatience(
        "The floor is still down while this line is quiet.",
        "I don't sit in silence during an incident.",
        "Hanging up. I will call your lead from the hallway.",
    ),
    "anxious/email": impatience(
        "The client is waiting on a sentence I cannot send.",
        "Hello? The draft is still a draft.",
        "I'm hanging up and calling from the other attorney's desk.",
    ),
    "calm/printer_blank": impatience(
        "Blank pages are still coming out, if that helps the timeline.",
        "Still here. Tray two is still confused.",
        "I'll hang up and stop the printer myself.",
    ),
    "calm/vpn_split": impatience(
        "The tunnel still says connected. The share still doesn't open.",
        "Accounting closes the books today. Silence is expensive.",
        "Hanging up. I'll walk the file over on a laptop that still has the old profile.",
    ),
    "anxious/password_mobile": impatience(
        "The phone is still locked and the laptop is just sitting here judging me.",
        "Are you there? I don't want to lock the account from the phone too.",
        "I'm hanging up. I'll miss the on-call handoff.",
    ),
    "anxious/software_bit": impatience(
        "The old shortcut crashed again while I waited.",
        "Hello? I can delete the shortcut. I just need to know that's the fix.",
        "Hanging up before I reinstall the 32-bit one out of spite.",
    ),
    "calm/wifi": impatience(
        "The room is still on the guest name.",
        "People are reading the sponsor-code screen out loud. It's a lot.",
        "I'll hang up and move the meeting to the hallway.",
    ),
    "angry/badge": impatience(
        "I am standing at a door. A board preview does not wait on hold music.",
        "Red flash. Still red. Say something useful.",
        "Hanging up. I will have security meet me, and then I will ask who was on this line.",
    ),
    "angry/fileshare": impatience(
        "Mail works. The share does not. I have told you this.",
        "Half the wing is waiting on a folder.",
        "Hanging up. Do not put this on a building bridge or I will undo it.",
    ),
}


PROFILES = {
    "password_purge": ("555-0114", {"title": "Campaign coordinator", "site": "Floor 2, marketing bay", "account": "mellery"}),
    "printer_sam": ("555-0118", {"title": "Staff accountant", "site": "Floor 2, finance row", "account": "sokonkwo"}),
    "printer_jordan": ("555-0121", {"title": "Producer", "site": "Studio B", "account": "jhale"}),
    "vpn_alex": ("555-0133", {"title": "Field engineer", "site": "Remote, East", "account": "anguyen"}),
    "software_casey": ("555-0144", {"title": "Product designer", "site": "Floor 2, design pit", "account": "cbrooks"}),
    "password_priya": ("555-0152", {"title": "Account executive", "site": "Floor 2, sales pit", "account": "praman"}),
    "vpn_riley": ("555-0160", {"title": "Customer success manager", "site": "Floor 2, CS", "account": "rcho"}),
    "outage_harper": ("555-0177", {"title": "Floor manager", "site": "Floor 2, ops desk", "account": "hquinn"}),
    "software_devon": ("555-0148", {"title": "Product designer", "site": "Floor 2, design pit", "account": "dpark"}),
    "outage_quinn": ("555-0180", {"title": "Regional manager", "site": "Regional office", "account": "qvasquez"}),
    "email_nora": ("555-0210", {"title": "Counsel", "site": "Floor 4, legal", "account": "npatel"}),
    "printer_ines": ("555-0214", {"title": "Controller", "site": "Floor 2, finance", "account": "imoreau"}),
    "vpn_lee": ("555-0222", {"title": "Accounting systems", "site": "Floor 2, accounting", "account": "lokada"}),
    "password_avery": ("555-0231", {"title": "Support lead", "site": "Floor 2, help desk", "account": "alin"}),
    "software_remy": ("555-0240", {"title": "Editor", "site": "Floor 3, editorial", "account": "rcosta"}),
    "wifi_omar": ("555-0248", {"title": "Facilities tech", "site": "Conference wing", "account": "oshah"}),
    "badge_chris": ("555-0101", {"title": "Chief Revenue Officer", "site": "Exec suite", "account": "cadelman"}),
    "fileshare_sloane": ("555-0255", {"title": "Regional director", "site": "South wing", "account": "sibarra"}),
}


def patience_for(personality: str, vip: bool, tuesday: bool) -> dict:
    table = {
        "calm": {"max": 110, "drain": 0.45, "hold_mult": 2.0, "slow_after": 18, "slow_mult": 1.65, "irrelevant_hit": 12, "snap_stress": 6, "hangup": True},
        "anxious": {"max": 96, "drain": 0.55, "hold_mult": 2.15, "slow_after": 14, "slow_mult": 1.8, "irrelevant_hit": 14, "snap_stress": 9, "hangup": True},
        "angry": {"max": 80, "drain": 0.62, "hold_mult": 2.35, "slow_after": 11, "slow_mult": 1.9, "irrelevant_hit": 16, "snap_stress": 12, "hangup": True},
    }
    row = dict(table[personality])
    if vip:
        row.update({"max": 72, "drain": 0.72, "hold_mult": 2.5, "slow_after": 8, "slow_mult": 2.0, "irrelevant_hit": 18, "snap_stress": 16, "hangup": True})
    if tuesday and not vip:
        row["max"] = int(round(row["max"] * 0.82))
        row["drain"] = round(row["drain"] * 1.12, 3)
        row["irrelevant_hit"] = int(row["irrelevant_hit"]) + 2
        row["snap_stress"] = int(row["snap_stress"]) + 2
    if tuesday and vip:
        row["max"] = 64
        row["drain"] = 0.78
    return row


def attach(call: dict, tuesday: bool) -> dict:
    cid = str(call["id"])
    voice = str(call["voice_dir"])
    phone, profile = PROFILES[cid]
    pack, irrelevant = INTAKE[voice]
    call["phone"] = phone
    call["profile"] = profile
    call["vip"] = cid == "badge_chris"
    call["patience"] = patience_for(str(call["personality"]), bool(call["vip"]), tuesday)
    call["intake"] = {"need": 3, "questions": questions(pack, irrelevant)}
    call["impatience"] = IMPATIENCE[voice]
    for choice in call.get("diagnose", {}).get("choices", []):
        if isinstance(choice, dict) and "vague" not in choice:
            choice["vague"] = VAGUE.get(str(choice.get("id", "")), "Possible cause, still vague")
    return call


def close_block(ack: str, mid: str, curt: str) -> dict:
    return {
        "prompt": "Close the call. The sentence you pick is your tone score.",
        "choices": [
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
        ],
    }


def choice(cid: str, text: str, vague: str, correct: bool, reply: str, stress: int) -> dict:
    return {
        "id": cid,
        "text": text,
        "vague": vague,
        "correct": correct,
        "reply": reply,
        "line_id": f"diagnose_{cid}",
        "stress": stress,
    }


def roasts(personality: str) -> dict:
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
            "B": "Lead: Resolved. They are still emailing you just to confirm.",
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
    return table[personality]


def tuesday_calls() -> list[dict]:
    specs = [
        {
            "id": "email_nora",
            "title": "Can't Send As",
            "ticket_id": "NW-21014",
            "caller_name": "Nora Patel",
            "caller_id": "nora_patel",
            "department": "Legal",
            "subject": "Shared mailbox opens, send is denied",
            "personality": "anxious",
            "mood": "rushed",
            "call_type": "email",
            "voice_dir": "anxious/email",
            "difficulty": "hard",
            "target_seconds": 75,
            "stress_passive": 0.08,
            "overtime_stress": 0.42,
            "intro": "Hi, sorry, Legal told me to answer the client from the shared mailbox and Outlook says I am not allowed to send as it. The draft is just sitting there.",
            "wrong_name": "That is not my name. Please look again. The client is waiting on this sentence.",
            "right_name": "Yes, Nora Patel. Thank you. The mailbox is legal-clients, and I can read it.",
            "ack_good": "Okay. Okay. A real greeting. I can work with that.",
            "ack_bad": "I called for help sending a letter, not for a tone.",
            "hold": "The hold music is not going to acquire Send As rights. I'm still here. Barely.",
            "diag_prompt": "She can read the shared mailbox and cannot send as it. The KB wants the permission, not a password reset.",
            "right": choice(
                "send_as",
                "Send As was never granted on the shared mailbox. Read access is not send access.",
                "A permission on the mailbox",
                True,
                "Send As. Yes. I can open the mailbox. I cannot be it. That matches.",
                0,
            ),
            "wrong": choice(
                "password",
                "Her password expired. Reset it and have her sign in to Outlook again.",
                "Something about her password",
                False,
                "My password works. I am staring at the mailbox. Please don't reset me out of it.",
                12,
            ),
            "resolve_prompt": "Follow the KB in order. Resetting the password does not grant Send As.",
            "steps": [
                {"id": "mailbox", "text": "Confirm the shared mailbox on the ticket, not her personal address."},
                {"id": "grant", "text": "Grant Send As on that mailbox. Leave Read in place."},
                {"id": "test", "text": "Have her send a one-line test to the client thread and watch it leave Drafts."},
            ],
            "success": "It sent. The draft is gone. I owe you a calmer version of this call.",
            "esc_label": "Escalate to messaging",
            "esc_ok": False,
            "esc_reply": "Tier two can have it after the client has it. I needed the permission, not a transfer.",
            "esc_stress": 8,
            "closes": (
                "Thank you. I'll stop guessing at mailbox rights.",
                "Good. I'll tell counsel the client mail went out.",
                "Fine. I have to go be a lawyer now.",
            ),
            "sop": {
                "kb_id": "NW-KB-MAIL-08",
                "title": "Send As on a shared mailbox",
                "lines": [
                    "Read access does not include Send As.",
                    "Root cause to pick: missing Send As on the shared mailbox, not an expired password.",
                    "Then, in order:",
                    "1. Confirm the shared mailbox name on the ticket.",
                    "2. Grant Send As. Do not reset the password.",
                    "3. Watch a test message leave Drafts.",
                ],
                "warn": "A password reset locks her out of a mailbox she can already open.",
            },
        },
        {
            "id": "printer_ines",
            "title": "Blank Pages",
            "ticket_id": "NW-21028",
            "caller_name": "Ines Moreau",
            "caller_id": "ines_moreau",
            "department": "Finance",
            "subject": "FIN-2F prints blank after the tray refill",
            "personality": "calm",
            "mood": "precise",
            "call_type": "printer",
            "voice_dir": "calm/printer_blank",
            "difficulty": "hard",
            "target_seconds": 80,
            "stress_passive": 0.05,
            "overtime_stress": 0.34,
            "intro": "Hello. Finance printer FIN-2F is awake and printing blank pages. The queue is moving, which is new, and useless.",
            "wrong_name": "That's a different person. The controller is Ines.",
            "right_name": "Yes. Ines Moreau. Tray two is the one wasting paper.",
            "ack_good": "Thank you. That's the greeting I was hoping for.",
            "ack_bad": "We can be short with the printer. Not with each other.",
            "hold": "Hold is fine for a minute. Blank pages are not a reason to linger.",
            "diag_prompt": "Pages feed, and they come out blank, after a tray refill. The KB wants the paper mapping, not a hardware swap.",
            "right": choice(
                "paper",
                "Driver still expects labels in tray 2. The tray was refilled with plain letter.",
                "Something about the paper or the tray",
                True,
                "The driver wants labels. The tray has letter. That's the blank page. Thank you.",
                0,
            ),
            "wrong": choice(
                "hardware",
                "The printer is failing. Put in a facilities replace and stop using it.",
                "The printer hardware is dying",
                False,
                "It picks up paper and prints nothing. Replacing the whole unit is a big guess.",
                10,
            ),
            "resolve_prompt": "Follow the KB in order. A replace request leaves the driver wrong.",
            "steps": [
                {"id": "tray", "text": "Set tray 2 to plain letter, matching what facilities loaded."},
                {"id": "driver", "text": "Clear the mismatch warning on FIN-2F and apply the driver default."},
                {"id": "test", "text": "Print a one-page test with ink on it while Ines watches."},
            ],
            "success": "A real page. With words. I'll tell facilities which tray is letter.",
            "esc_label": "Escalate a hardware replace",
            "esc_ok": False,
            "esc_reply": "A new printer with the same driver will still look for labels. I'd rather not.",
            "esc_stress": 8,
            "closes": (
                "Appreciated. I'll note the tray on our side too.",
                "Good. We'll run the invoices.",
                "All right. I have a close to get back to.",
            ),
            "sop": {
                "kb_id": "NW-KB-PRN-06",
                "title": "Blank pages after a tray refill",
                "lines": [
                    "A moving queue plus blank paper is a stock mismatch, not a dead device.",
                    "Root cause to pick: tray 2 media does not match the driver.",
                    "Then, in order:",
                    "1. Set the tray to the paper that is actually in it.",
                    "2. Clear the mismatch warning.",
                    "3. Print a one-page test that has ink on it.",
                ],
                "warn": "A hardware replace does not fix a driver that still asks for labels.",
            },
        },
        {
            "id": "vpn_lee",
            "title": "Split Tunnel",
            "ticket_id": "NW-21040",
            "caller_name": "Lee Okada",
            "caller_id": "lee_okada",
            "department": "Accounting",
            "subject": "VPN connects, finance share times out",
            "personality": "calm",
            "mood": "steady",
            "call_type": "vpn",
            "voice_dir": "calm/vpn_split",
            "difficulty": "hard",
            "target_seconds": 80,
            "stress_passive": 0.05,
            "overtime_stress": 0.36,
            "intro": "Hi. VPN says connected after the profile update, and the finance share still times out. The public portal opens, so I don't think you want my password.",
            "wrong_name": "Not the name on the ticket. I'm Lee.",
            "right_name": "Lee Okada. Yes. The ten-dot-four network is the one that vanished.",
            "ack_good": "Good. Let's treat it like a profile, not a password.",
            "ack_bad": "That's a sharp way to start a routing problem.",
            "hold": "I can hold. The share will still be timing out when you come back.",
            "diag_prompt": "The tunnel is up, the portal loads, and only the finance VLAN fails after today's profile push.",
            "right": choice(
                "split",
                "The updated profile omitted the finance VLAN. Split tunnel is incomplete.",
                "Something about the tunnel routes",
                True,
                "Missing route. The new profile connected and forgot ten-dot-four. That tracks.",
                0,
            ),
            "wrong": choice(
                "password",
                "The VPN password is stale. Reset it and reconnect.",
                "Something about the VPN password",
                False,
                "It already says connected. A new password won't invent a route.",
                10,
            ),
            "resolve_prompt": "Follow the KB in order. A password reset leaves the route missing.",
            "steps": [
                {"id": "vlan", "text": "Confirm the ticket profile should include the finance VLAN."},
                {"id": "reimport", "text": "Reimport the current Northwave profile over the incomplete one."},
                {"id": "share", "text": "Reconnect and have Lee open the finance share once."},
            ],
            "success": "The share opened. I'll tell the other two on the new profile to call if theirs didn't.",
            "esc_label": "Escalate to network",
            "esc_ok": False,
            "esc_reply": "Network can have the pattern later. I needed the route reimported.",
            "esc_stress": 7,
            "closes": (
                "Thank you. I'll note which profile still has the VLAN.",
                "Good. Back to the close.",
                "Fine. Send the notes. I have numbers waiting.",
            ),
            "sop": {
                "kb_id": "NW-KB-NET-09",
                "title": "VPN up, one VLAN missing",
                "lines": [
                    "Connected plus a loading portal means the password worked.",
                    "Root cause to pick: the new profile dropped the finance VLAN.",
                    "Then, in order:",
                    "1. Confirm the finance network is supposed to be in the profile.",
                    "2. Reimport the current profile.",
                    "3. Open the finance share once before you close.",
                ],
                "warn": "Resetting the password does not add a route.",
            },
        },
        {
            "id": "password_avery",
            "title": "Phone Token",
            "ticket_id": "NW-21055",
            "caller_name": "Avery Lin",
            "caller_id": "avery_lin",
            "department": "Support",
            "subject": "Laptop signs in, phone says the password expired",
            "personality": "anxious",
            "mood": "frayed",
            "call_type": "password_reset",
            "voice_dir": "anxious/password_mobile",
            "difficulty": "hard",
            "target_seconds": 75,
            "stress_passive": 0.09,
            "overtime_stress": 0.44,
            "intro": "Hi, um, my laptop is signed in and my phone says the password is expired, and under that there's an old token error. I don't want to retry until it locks.",
            "wrong_name": "No, that's not me. I'm Avery. Please don't lock anything while you look.",
            "right_name": "Yes, Avery Lin. The laptop is fine. It's the phone.",
            "ack_good": "Thank you. I was worried this would start with a lecture.",
            "ack_bad": "I work on this floor. I know a bad greeting when I hear one.",
            "hold": "I can hold. I won't tap the phone again while I wait. Probably.",
            "diag_prompt": "The laptop password works. The phone has an expired-password banner and a stale token after an app update.",
            "right": choice(
                "mobile",
                "Stale cached profile on the phone. Conditional access wants a fresh token. The laptop password is fine.",
                "Something on the phone, not the laptop",
                True,
                "The old profile. Yes. The laptop never asked. I knew it wasn't Caps Lock.",
                0,
            ),
            "wrong": choice(
                "caps",
                "Caps Lock on the phone keyboard. Have them retype the laptop password there.",
                "A typing issue",
                False,
                "Caps Lock is not it. The laptop took the same password ten minutes ago.",
                11,
            ),
            "resolve_prompt": "Follow the KB in order. Do not reset the directory password.",
            "steps": [
                {"id": "cache", "text": "Remove the cached company profile from the phone. Leave the laptop signed in."},
                {"id": "token", "text": "Register a fresh conditional-access token on the phone."},
                {"id": "watch", "text": "Watch one phone sign-in to mail before you close."},
            ],
            "success": "The phone is in. I didn't lock the account. That's the whole wish.",
            "esc_label": "Escalate a password reset",
            "esc_ok": False,
            "esc_reply": "Please don't reset a password the laptop just accepted. I'll wait if you can do the phone.",
            "esc_stress": 8,
            "closes": (
                "Thank you. I'll tell the next agent it's the phone profile, not the directory.",
                "Good. I'll get back on the queue.",
                "Okay. I have calls of my own.",
            ),
            "sop": {
                "kb_id": "NW-KB-ID-11",
                "title": "Laptop works, phone token is stale",
                "lines": [
                    "If the laptop just signed in, the directory password is not the cause.",
                    "Root cause to pick: a cached phone profile and a stale conditional-access token.",
                    "Then, in order:",
                    "1. Remove the cached profile from the phone only.",
                    "2. Register a fresh token.",
                    "3. Watch the phone open mail.",
                ],
                "warn": "A directory password reset will lock the laptop that currently works.",
            },
        },
        {
            "id": "software_remy",
            "title": "Wrong Bitness",
            "ticket_id": "NW-21063",
            "caller_name": "Remy Costa",
            "caller_id": "remy_costa",
            "department": "Editorial",
            "subject": "Catalog install succeeded, old shortcut still crashes",
            "personality": "anxious",
            "mood": "impatient",
            "call_type": "software",
            "voice_dir": "anxious/software_bit",
            "difficulty": "hard",
            "target_seconds": 75,
            "stress_passive": 0.08,
            "overtime_stress": 0.4,
            "intro": "Hi. Software Center said the install worked, and the desktop shortcut still crashes with a 32-bit plugin error. There's another icon in the Start menu I haven't trusted.",
            "wrong_name": "Wrong person. I'm Remy. The shortcut is still crashing.",
            "right_name": "Remy Costa. Yes. Please don't send me back to the forum installer.",
            "ack_good": "Okay. Good. Tell me which icon is the real one.",
            "ack_bad": "I am already crashed. The greeting didn't need to be.",
            "hold": "Holding. The old shortcut just crashed again, if you want the live demo.",
            "diag_prompt": "The catalog build reported success. The shortcut they keep launching is the old 32-bit leftover.",
            "right": choice(
                "bitness",
                "The 64-bit catalog app is installed. The desktop shortcut still points at the 32-bit leftover.",
                "Two copies, and the wrong one launches",
                True,
                "The old shortcut. I knew I should have looked at the Start menu. Okay.",
                0,
            ),
            "wrong": choice(
                "forum",
                "Have them download the forum build again and run it as admin.",
                "An outside installer",
                False,
                "The forum build is how we got the leftover. Please don't send me back there.",
                12,
            ),
            "resolve_prompt": "Follow the KB in order. Reinstalling from a forum fails the ticket.",
            "steps": [
                {"id": "remove", "text": "Remove the 32-bit leftover and its desktop shortcut."},
                {"id": "confirm", "text": "Confirm the 64-bit catalog package is the one Software Center installed."},
                {"id": "launch", "text": "Launch that signed-in app once and watch the plugin error stay gone."},
            ],
            "success": "The Start menu one opened. No plugin error. I'll delete the muscle memory.",
            "esc_label": "Escalate to packaging",
            "esc_ok": False,
            "esc_reply": "Packaging already did their job. The shortcut was me. I'd like to finish it here.",
            "esc_stress": 7,
            "closes": (
                "Thanks. I'll tell editorial which icon is real.",
                "Good. Back to the piece.",
                "Yep. Hanging up before I reinstall the wrong one.",
            ),
            "sop": {
                "kb_id": "NW-KB-SW-09",
                "title": "Catalog build beside a 32-bit leftover",
                "lines": [
                    "A success message plus a crashing shortcut means they are launching the old binary.",
                    "Root cause to pick: 32-bit leftover, not a failed catalog install.",
                    "Then, in order:",
                    "1. Remove the leftover and the old shortcut.",
                    "2. Confirm the 64-bit catalog package.",
                    "3. Launch that one and watch it open.",
                ],
                "warn": "A forum installer is how the leftover got there.",
            },
        },
        {
            "id": "wifi_omar",
            "title": "Guest SSID",
            "ticket_id": "NW-21077",
            "caller_name": "Omar Shah",
            "caller_id": "omar_shah",
            "department": "Facilities",
            "subject": "Cedar conference room fell back to the guest network",
            "personality": "calm",
            "mood": "dry",
            "call_type": "wifi",
            "voice_dir": "calm/wifi",
            "difficulty": "hard",
            "target_seconds": 80,
            "stress_passive": 0.05,
            "overtime_stress": 0.34,
            "intro": "Hello. Cedar conference room is offering Northwave Guest instead of Staff. Guests get a sponsor page and then get dropped. The hallway is fine.",
            "wrong_name": "That's not the facilities tech. I'm Omar.",
            "right_name": "Omar Shah. The access point in Cedar is the one that came back wrong.",
            "ack_good": "Good. It's the room, not a laptop. Glad we're starting there.",
            "ack_bad": "The room is full of people. We can skip the edge.",
            "hold": "Hold is fine. The sponsor page is still up on the projector, which is a choice.",
            "diag_prompt": "One room advertises Guest after a controller push. The hallway Staff network is healthy.",
            "right": choice(
                "ssid",
                "The Cedar access point fell back to the guest SSID after the controller push.",
                "Something about that room's network name",
                True,
                "The AP, not the laptops. Staff isn't even in the list in there. Yes.",
                0,
            ),
            "wrong": choice(
                "nic",
                "Replace the wireless card in the caller's laptop.",
                "One laptop's wireless card",
                False,
                "My laptop works in the hallway. So does everyone else's. It's the room.",
                10,
            ),
            "resolve_prompt": "Follow the KB in order. Swapping a laptop card leaves the room on Guest.",
            "steps": [
                {"id": "name", "text": "Confirm Cedar should broadcast Northwave-Staff, not Guest."},
                {"id": "push", "text": "Re-push the Staff profile to that access point."},
                {"id": "join", "text": "Have someone in the room join Staff and open the portal."},
            ],
            "success": "Staff is back on the list. I'll tell the meeting they can stop reading the sponsor page.",
            "esc_label": "Escalate a laptop replacement",
            "esc_ok": False,
            "esc_reply": "New laptops will join the same wrong name. Let's fix the access point.",
            "esc_stress": 8,
            "closes": (
                "Thanks. I'll note the controller push on the facilities log.",
                "Good. The meeting can start.",
                "All right. I have three more rooms to walk.",
            ),
            "sop": {
                "kb_id": "NW-KB-NET-12",
                "title": "One room on the guest SSID",
                "lines": [
                    "If the hallway works and the room does not, it is the access point.",
                    "Root cause to pick: Cedar fell back to Northwave Guest.",
                    "Then, in order:",
                    "1. Confirm the room should be on Staff.",
                    "2. Re-push that AP's profile.",
                    "3. Join Staff from inside the room.",
                ],
                "warn": "Replacing a laptop wireless card does not rename the SSID.",
            },
        },
        {
            "id": "badge_chris",
            "title": "VIP Badge",
            "ticket_id": "NW-21002",
            "caller_name": "Chris Adelman",
            "caller_id": "chris_adelman",
            "department": "Office of the CRO",
            "subject": "Exec elevator rejects the primary badge",
            "personality": "angry",
            "mood": "clipped",
            "call_type": "badge",
            "voice_dir": "angry/badge",
            "difficulty": "hard",
            "target_seconds": 65,
            "stress_passive": 0.2,
            "overtime_stress": 0.65,
            "intro": "Chris Adelman. The executive elevator just refused my badge, the reader flashed red twice, and I have a board preview in four minutes. Do not reboot every door in the building.",
            "wrong_name": "That is not my name. Read the ticket. I don't have time to spell it twice.",
            "right_name": "Yes. Now look at the token, not the door.",
            "ack_good": "Good. Talk to me like this is one badge.",
            "ack_bad": "Fix the tone or get me security. The preview will not move.",
            "hold": "I do not hold in a stairwell before a board preview. The music can stop.",
            "diag_prompt": "One badge fails on the exec reader. The lobby worked an hour ago. A lost spare was revoked, and this badge was copied from that spare.",
            "right": choice(
                "spare",
                "The lost spare was revoked, and the primary badge still carries that spare's certificate.",
                "Something about this badge's token",
                True,
                "The spare. Yes. Revoking it stranded the badge I am holding. Fix that, not the building.",
                0,
            ),
            "wrong": choice(
                "readers",
                "Reboot every reader on the exec floor and wait for them to resync.",
                "Reboot the door readers",
                False,
                "Other people are walking through that door. You will not reboot the floor for one badge.",
                14,
            ),
            "resolve_prompt": "Follow the KB in order. Rebooting readers is the trap.",
            "steps": [
                {"id": "serial", "text": "Match the badge serial to the primary token, not the lost spare."},
                {"id": "revoke", "text": "Keep the spare revoked. Push a new certificate to the primary only."},
                {"id": "test", "text": "Have Chris tap the exec reader once and confirm a green light."},
            ],
            "success": "Green. I'm walking in. Note that the spare stays dead.",
            "esc_label": "Reboot all exec readers",
            "esc_ok": False,
            "esc_reply": "No. That is how you turn one badge into a floor incident. I needed a certificate.",
            "esc_stress": 14,
            "closes": (
                "Noted. The spare stays revoked. Don't make me call back.",
                "Good. Update the ticket before the preview starts.",
                "We're done. I have a room waiting.",
            ),
            "sop": {
                "kb_id": "NW-KB-SEC-04",
                "title": "Primary badge cloned from a revoked spare",
                "lines": [
                    "One red reader and a working lobby means the badge, not the building.",
                    "Root cause to pick: the primary still holds the revoked spare's certificate.",
                    "Then, in order:",
                    "1. Match the serial to the primary token.",
                    "2. Leave the spare revoked. Push a new cert to the primary only.",
                    "3. Watch one green tap on the exec reader.",
                ],
                "warn": "Rebooting every reader is the wrong close. Other people are already getting in.",
            },
            "roast_s": "Lead: The CRO is in the room and still speaking to you. That is the review.",
        },
        {
            "id": "fileshare_sloane",
            "title": "Not The Building",
            "ticket_id": "NW-21088",
            "caller_name": "Sloane Ibarra",
            "caller_id": "sloane_ibarra",
            "department": "Regional",
            "subject": "File share down, mail and VPN still up",
            "personality": "angry",
            "mood": "sharp",
            "call_type": "fileshare",
            "voice_dir": "angry/fileshare",
            "difficulty": "hard",
            "target_seconds": 70,
            "stress_passive": 0.16,
            "overtime_stress": 0.55,
            "intro": "Half this wing cannot open the file share. Mail sends. VPN stays up. If you call this a building outage I will call it back.",
            "wrong_name": "Wrong name. I'm Sloane. The share is what's down.",
            "right_name": "Sloane Ibarra. Good. Now don't escalate the whole building.",
            "ack_good": "Hello. Good. Listen to which thing is actually down.",
            "ack_bad": "Start over, or transfer me to someone who can tell mail from a file server.",
            "hold": "I can hear hold music and a dead share. One of those is your problem to fix.",
            "diag_prompt": "Mail and VPN work. The file share timed out after the server failed onto a dead NIC. A building-wide bridge is the trap.",
            "right": choice(
                "failover",
                "The file server failed over onto a dead NIC. Fail it back. This is not a building outage.",
                "One server, not the whole floor",
                True,
                "The dead interface. Yes. I can see it in red. Mail never left. Don't page the bridge.",
                0,
            ),
            "wrong": choice(
                "building",
                "Building-wide outage. Escalate SEV-2 and reimage the caller's laptop.",
                "Everything is down",
                False,
                "Mail just sent. You will not reimage me and you will not page the building.",
                14,
            ),
            "resolve_prompt": "The KB close is the NIC failback. Escalating SEV-2 is the Monday outage habit, and it is wrong here.",
            "steps": [
                {"id": "scope", "text": "Confirm mail and VPN are up, so this is not a floor-wide incident."},
                {"id": "nic", "text": "Fail the file server back to the live NIC."},
                {"id": "open", "text": "Have Sloane open the share once before you close."},
            ],
            "success": "The folder opened. Leave the bridge alone.",
            "esc_label": "Escalate as SEV-2",
            "esc_ok": False,
            "esc_reply": "I said not the building. Mail works. Undo that page if you already sent it.",
            "esc_stress": 12,
            "closes": (
                "Fine. Note that mail never died, so the next agent doesn't repeat this.",
                "Good. Update the ticket. The wing is already behind.",
                "We're done. Don't call it an outage in the notes.",
            ),
            "sop": {
                "kb_id": "NW-KB-INC-04",
                "title": "File share only — dead NIC",
                "lines": [
                    "Mail up and VPN up means it is not the Monday building outage.",
                    "Root cause to pick: file server failed onto a dead NIC.",
                    "Then, in order:",
                    "1. Confirm mail and VPN still work.",
                    "2. Fail the server back to the live NIC.",
                    "3. Open the share once.",
                ],
                "warn": "Escalate as SEV-2 is the trap. That was the right close yesterday. It is the wrong close today.",
            },
        },
    ]
    calls = []
    for spec in specs:
        personality = spec["personality"]
        call = {
            "schema": 1,
            "id": spec["id"],
            "call_type": spec["call_type"],
            "title": spec["title"],
            "ticket_id": spec["ticket_id"],
            "caller_name": spec["caller_name"],
            "caller_id": spec["caller_id"],
            "department": spec["department"],
            "subject": spec["subject"],
            "difficulty": spec["difficulty"],
            "target_seconds": spec["target_seconds"],
            "personality": personality,
            "mood": spec["mood"],
            "voice": "AI",
            "voice_dir": spec["voice_dir"],
            "stress_passive": spec["stress_passive"],
            "overtime_stress": spec["overtime_stress"],
            "sop": spec["sop"],
            "grade_roast": roasts(personality),
            "ring": {
                "caption": "*ring ring* — Floor 2 inbound",
                "intro": spec["intro"],
                "line_id": "ring_intro",
            },
            "name_check": {
                "hint": "They said a name. Type it. The directory will not fill it in for you.",
                "wrong_reply": spec["wrong_name"],
                "wrong_line_id": "name_wrong",
                "correct_reply": spec["right_name"],
                "correct_line_id": "name_correct",
                "max_attempts": 2,
                "stress_wrong": 14 if personality == "angry" else 11,
            },
            "greet": {
                "hint": "Type your greeting. QA scores a hello plus an offer to help.",
                "ack_good": spec["ack_good"],
                "ack_good_line_id": "greet_ack",
                "ack_bad": spec["ack_bad"],
                "ack_bad_line_id": "greet_bad",
            },
            "diagnose": {
                "prompt": spec["diag_prompt"],
                "choices": [spec["right"], spec["wrong"]],
            },
            "resolve": {
                "prompt": spec["resolve_prompt"],
                "steps": spec["steps"],
                "wrong_order_stress": 10,
                "success_reply": spec["success"],
                "success_line_id": "resolve_success",
            },
            "escalate": {
                "label": spec["esc_label"],
                "correct": spec["esc_ok"],
                "reply": spec["esc_reply"],
                "line_id": "escalate",
                "stress": spec["esc_stress"],
            },
            "close": close_block(*spec["closes"]),
            "hold": {
                "line_id": "hold_warn",
                "text": spec["hold"],
                "patience": 18,
                "drain": 1.0,
                "snap_stress": 10,
            },
        }
        if spec["id"] == "badge_chris":
            call["grade_roast"]["S"] = spec["roast_s"]
        calls.append(attach(call, tuesday=True))
    return calls


def walk_lines(call: dict) -> list[dict]:
    personality = str(call.get("personality", "calm"))
    call_type = str(call.get("call_type", ""))
    voice_dir = str(call.get("voice_dir") or call.get("id"))
    voice = PERSONALITY_VOICE.get(personality, PERSONALITY_VOICE["calm"])
    found: list[dict] = []

    def add(line_id: str, text: str) -> None:
        if not line_id or not text:
            return
        found.append(
            {
                "id": line_id,
                "personality": personality,
                "call_type": call_type,
                "mood": "neutral",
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
    for choice_row in (call.get("diagnose") or {}).get("choices") or []:
        if isinstance(choice_row, dict):
            add(str(choice_row.get("line_id", "")), str(choice_row.get("reply", "")))
    res = call.get("resolve") or {}
    add(str(res.get("success_line_id", "")), str(res.get("success_reply", "")))
    add(str(res.get("failure_line_id", "")), str(res.get("failure_reply", "")))
    add(str(res.get("partial_line_id", "")), str(res.get("partial_reply", "")))
    esc = call.get("escalate") or {}
    add(str(esc.get("line_id", "")), str(esc.get("reply", "")))
    for choice_row in (call.get("close") or {}).get("choices") or []:
        if isinstance(choice_row, dict):
            add(str(choice_row.get("line_id", "")), str(choice_row.get("reply", "")))
    hold = call.get("hold") or {}
    add(str(hold.get("line_id", "")), str(hold.get("text", "")))
    for question in (call.get("intake") or {}).get("questions") or []:
        if isinstance(question, dict):
            add(str(question.get("line_id", "")), str(question.get("answer", "")))
    for beat in call.get("impatience") or []:
        if isinstance(beat, dict):
            add(str(beat.get("line_id", "")), str(beat.get("text", "")))
    return found


def rebuild_manifest(calls: list[dict]) -> None:
    needed: dict[tuple[str, str], dict] = {}
    types: list[str] = []
    for call in calls:
        ctype = str(call.get("call_type", ""))
        if ctype and ctype not in types:
            types.append(ctype)
        for line in walk_lines(call):
            key = (str(line["voice_dir"]), str(line["id"]))
            prior = needed.get(key)
            if prior is not None and prior["text"] != line["text"]:
                raise SystemExit(f"Voice drift for {key[0]}:{key[1]}")
            needed[key] = line
    old_lines: list[dict] = []
    if MANIFEST.exists():
        old_lines = list(load(MANIFEST).get("lines") or [])
    lines: list[dict] = []
    seen: set[tuple[str, str]] = set()
    for old in old_lines:
        if not isinstance(old, dict):
            continue
        key = (str(old.get("voice_dir", "")), str(old.get("id", "")))
        fresh = needed.get(key)
        if fresh is None:
            continue
        if str(old.get("text", "")) == str(fresh["text"]):
            lines.append(old)
        else:
            lines.append(fresh)
        seen.add(key)
    for key, line in needed.items():
        if key not in seen:
            lines.append(line)
    manifest = {
        "version": 1,
        "note": (
            "Placeholder voice map for Service Desk. Drop OGG, WAV, or MP3 at file "
            "and the desk plays it through CallVoice. Captions use text. "
            "Clips may be espeak stand-ins until real VO is baked. "
            "Same personality + call_type shares one folder so variants scale without new audio. "
            "password_purge keeps its original folder because those lines name Morgan. "
            "Intake answers and impatience lines live in the same folder."
        ),
        "personalities": {
            "calm": {"label": "Calm", **PERSONALITY_VOICE["calm"]},
            "anxious": {"label": "Anxious", **PERSONALITY_VOICE["anxious"]},
            "angry": {"label": "Angry", **PERSONALITY_VOICE["angry"]},
        },
        "call_types": types,
        "lines": lines,
    }
    dump(MANIFEST, manifest)
    print(f"Manifest lines: {len(lines)}")


def apply() -> None:
    monday_ids = {
        "password_purge",
        "printer_sam",
        "printer_jordan",
        "vpn_alex",
        "software_casey",
        "password_priya",
        "vpn_riley",
        "outage_harper",
        "software_devon",
        "outage_quinn",
    }
    existing: list[dict] = []
    for path in sorted(CALLS.glob("*.json")):
        call = load(path)
        if call.get("id") in monday_ids:
            call = attach(call, tuesday=False)
            dump(path, call)
            existing.append(call)
        elif path.name.startswith("email_") or path.stem in {
            "printer_ines",
            "vpn_lee",
            "password_avery",
            "software_remy",
            "wifi_omar",
            "badge_chris",
            "fileshare_sloane",
        }:
            continue
        else:
            existing.append(call)
    tuesday = tuesday_calls()
    for call in tuesday:
        dump(CALLS / f"{call['id']}.json", call)
    by_id = {c["id"]: c for c in existing}
    by_id.update({c["id"]: c for c in tuesday})
    # Stable order: Monday files as stored, then Tuesday queue order.
    ordered = [by_id[c["id"]] for c in existing] + tuesday
    rebuild_manifest(ordered)
    monday_path = ROOT / "data" / "shift_monday.json"
    monday = load(monday_path)
    monday["caller_id_percent"] = 0
    dump(monday_path, monday)
    dump(
        ROOT / "data" / "shift_tuesday.json",
        {
            "id": "tuesday",
            "label": "Tuesday",
            "floor": "Northwave Corp — Floor 2",
            "base_pay": 186,
            "retirement_goal": 3000000,
            "start_stress": 20,
            "caller_id_percent": 0,
            "calls": [f"res://data/calls/{c['id']}.json" for c in tuesday],
            "note": "Harder than Monday: lower patience, email and badge are new, Chris Adelman is a VIP, and the file-share call punishes a Monday-style SEV-2.",
        },
    )
    print(f"Patched {len(existing)} Monday-side calls, wrote {len(tuesday)} Tuesday calls")


if __name__ == "__main__":
    apply()
