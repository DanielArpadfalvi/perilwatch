# PerilWatch – Danger alerts & death log for WoW: Forever

**Stop dying to things you never saw coming.** PerilWatch warns you before a pull goes wrong and keeps a private log of every death and close call, so you can learn from it (and so the community can map where Forever really kills people).

Built for **Hardcore**, useful on every Forever realm.

## Features
- **Danger alerts:** big on-screen warning (plus optional sound) when you target or a nameplate shows:
  - elites while you are solo,
  - mobs 3+ levels above you (configurable),
  - skull-level mobs and bosses.
- **Multi-pull warning:** "3 MOBS ON YOU!" the moment a pull gets out of hand.
- **Low health alert:** the cue to use your escape button *now*.
- **Death & close-call log:** zone, position, your level, and what hit you last. No character, guild or realm names are stored.
- **Export:** `/pw export` gives you a string to paste on the PerilWatch website. You get your personal death report, and if you choose to share it, the data feeds the community "Deadliest in Forever" stats.

## Commands
| Command | What it does |
|---|---|
| `/pw` | help |
| `/pw toggle` | alerts on/off |
| `/pw sound` | sound on/off |
| `/pw plates` | nameplate scanning on/off |
| `/pw level 3` | level difference that triggers a warning |
| `/pw lowhp 35` | low health threshold (%) |
| `/pw pull 3` | multi-pull threshold |
| `/pw stats` | your deaths and close calls |
| `/pw export` | export your log |
| `/pw reset confirm` | delete your local log |

## Privacy
PerilWatch never sends anything anywhere: WoW addons cannot access the internet. Your log stays in your SavedVariables until *you* copy and paste it.

## Free, forever
PerilWatch is free and open source (MIT), and every feature is free. If you want to support development, there's a link on the website. Thank you!

*PerilWatch is a fan project and is not affiliated with or endorsed by Blizzard Entertainment.*
