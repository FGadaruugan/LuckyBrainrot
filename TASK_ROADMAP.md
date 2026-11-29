# Lucky Brainrot — Main Game Task Roadmap

This roadmap applies to the MAIN LuckyBrainrot game, not the separate New Experience.

| TASK | Name | Status / Notes |
|---|---|---|
| 15 | Garden Restore | Previous task |
| 16 | Daily Rewards | Previous task |
| 17 | Mobile UI Optimization | Previous task |
| 18 | Economy & Game Balance | Installed successfully in Roblox Studio; user confirmed proceeding |
| 19 | New UI | Complete. User confirmed the UI and legacy LocalScript cleanup installer work in Studio. Garden/Book/Daily actions use BindableEvents; active gameplay clients are preserved. |
| 22 | Deferred Systems & Release Work | In progress. Initial Admin System added: Super Admin UserId 8464145260; Small Admin list empty and read-only by default. Includes player profile lookup, Money, Speed, Jump, Ban, Unban, and Kick. Studio install/test still pending; then complete full testing, bug fixes, final polish, and release. |

## Important project rules
- Continue with the MAIN LuckyBrainrot game.
- TASK 19 is **New UI**.
- Do not use TASK 19 for Admin System.
- The old TASK 19, TASK 20, and TASK 21 scope is postponed/combined into TASK 22.
- Keep the separate New Experience project distinct. Its HUD is only a visual reference when explicitly requested.
- Keep major task names only; do not split tasks into numbered subtasks unless requested.


## V2.0 BIG UPDATE — Proposed Plan

V1.0 is published. Keep the published V1 experience stable; build and test V2.0 in Studio before publishing the update to the main game.

### V2.0 goals
- Add a meaningful new progression loop beyond rolling and collecting.
- Expand Brainrot content and Garden progression.
- Give players repeatable goals between Daily Rewards.
- Improve mobile usability and clarity without replacing working systems unnecessarily.
- Preserve existing player profiles, Money, Inventory, Garden placement, Collection, and Daily Rewards data.

### Major work blocks
| Phase | Work | Estimate |
|---|---|---|
| 1 | V1 stabilization: verify TASK 22 Admin in Studio, check save/load, Garden restore, Money and Roll; fix release-blocking bugs | 2–3 days |
| 2 | V2 content: add a new Brainrot batch with configured rarity, roll odds, collection entries, and balanced values | 2–3 days |
| 3 | Garden progression: add a meaningful Garden upgrade/expansion path and ensure income scales safely | 2–3 days |
| 4 | Player goals: add repeatable quests/achievements that reward existing Money or controlled progression rewards | 2–3 days |
| 5 | Major progression feature: design and implement a Rebirth/Prestige loop only after economy and save schema are reviewed | 3–4 days |
| 6 | Mobile/UI polish: test Bag, Sell, Roll, Garden, Book, Daily and Admin on phone-sized layouts | 2 days |
| 7 | Full QA, economy exploit checks, save migration tests, trailer/screenshots, release notes, publish V2.0 | 3–4 days |

### Scope rules
- Target roughly 3–4 weeks of work; small tasks about 1 day, larger systems 2–4 days.
- Do not add trading in V2.0 unless the core update finishes early; trading requires separate anti-duplication and transaction safety work.
- No V2.0 feature may wipe or silently reset V1 player data.
- Keep each major task at a major TASK level; avoid fractional task numbering.
- V2.0 release only after Studio tests pass and a published build is verified.

### Suggested V2.0 headline
**NEW BRAINROTS • GARDEN PROGRESSION • QUESTS • REBIRTH**
