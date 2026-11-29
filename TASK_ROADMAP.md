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


## V2.0 BIG UPDATE — NEW YEAR EVENT

V1.0 is published. Keep the published V1 experience stable; build and test V2.0 in Studio before publishing the update to the main game.

### Confirmed V2.0 content
- Current V2.0 Brainrot name roster and Book organization are documented in [`V2_BRAINROT_BOOK.md`](V2_BRAINROT_BOOK.md). It lists all 60 proposed names by rarity and specifies version-first, rarity-second Book grouping; keep V1.0 entries intact.
- New Year limited-time event.
- Add **60 new Brainrots** with this rarity distribution:
  - **17 Normal**
  - **13 Rare**
  - **15 Legendary**
  - **6 Mythic**
  - **4 Divine**
  - **3 Secret**
  - **2 King**
- The rarity counts sum to 60.
- The **3 Secret** Brainrots are included in the Roll pool as the rarest Roll results.
- The **2 King** Brainrots are excluded from Roll entirely and must be discovered through separate hidden methods.
- Therefore **58 of the 60 new Brainrots** are in the Roll pool; only the 2 King Brainrots are hidden outside Roll.
- Current V1 roster count noted by user: **3 Normal, 4 Rare, 1 Legendary** (8 existing Brainrots). If retained, the roster after adding the 60 new ones will be 68 total.
- Roll progression expands to **Level 8**.
- **Auto Roll unlocks at Level 4**.

### Roll Level progression
| Roll Level | Roll interval | Multiplier | Unlock / change |
|---|---|---|---|
| Levels 1–3 | Existing values | Existing values | Keep current progression |
| Level 4 | 2.0s → 1.5s | 10x → 20x | Unlock Auto Roll |
| Level 5 | 1.5s | 20x → 30x | Multiplier increase |
| Level 6 | 1.5s | 30x → 40x | Multiplier increase |
| Level 7 | 1.5s → 1.0s | 40x → 50x | Faster Roll |
| Level 8 | 1.0s → 0.8s | 50x → 80x | Maximum Roll Level |

### Confirmed Roll odds — 58 Roll Brainrots

The user confirmed these exact per-Brainrot odds and quantities. Each listed item has its own chance; the counts in each row sum to 58 Roll Brainrots.

| Rarity | Quantity | Per-Brainrot odds |
|---|---:|---|
| Normal | 17 | 9 × 1/2; 4 × 1/3; 4 × 1/4 |
| Rare | 13 | 5 × 1/8; 4 × 1/16; 3 × 1/20; 1 × 1/30 |
| Legendary | 15 | 4 × 1/100; 4 × 1/150; 4 × 1/250; 3 × 1/500 |
| Mythic | 6 | 1 × 1/1.5K; 1 × 1/3K; 1 × 1/6K; 1 × 1/20K; 1 × 1/50K; 1 × 1/100K |
| Divine | 4 | 1 × 1/200K; 1 × 1/300K; 1 × 1/650K; 1 × 1/850K |
| Secret | 3 | 1 × 1/1M; 1 × 1/2M; 1 × 1/10M |
| **Roll total** | **58** | **58 individual Roll Brainrots** |

The 2 King Brainrots are separate from this table and are **not obtainable through Roll**; each must have a separate hidden discovery method. Together, 58 Roll Brainrots + 2 King Brainrots = 60 new Brainrots.

### Remaining V2.0 planning
- Define New Year event activities, event currency/rewards, event duration, and special discovery methods for Secret/King Brainrots before implementation.
- Define the names, values, and collection entries for all 60 new Brainrots. The Roll odds are now specified below.
- Review Garden progression and income balance against the new Brainrot values.
- Add quests/achievements only if they fit the New Year event scope and timeline.
- Preserve existing player profiles, Money, Inventory, Garden placement, Collection, and Daily Rewards data.

### Release sequence
1. Verify TASK 22 Admin and V1 save/load stability.
2. Implement and test Roll Level 4–8 and Auto Roll.
3. Add 58 Roll Brainrots, including the 3 extremely rare Secret results; add 2 King Brainrots as hidden non-Roll discoveries.
4. Build the New Year event content and UI.
5. Test mobile/PC, progression, economy exploits, and save migration.
6. Prepare trailer/release notes and publish V2.0 only after Studio testing passes.

### Scope rules
- Work on the MAIN LuckyBrainrot game.
- Keep major task names only; no fractional TASK numbering.
- No V2.0 feature may wipe or silently reset V1 player data.
- Trading remains out of scope unless the update finishes early and anti-duplication protections are designed.
- Treat exact event dates and King discovery conditions as **not yet specified**. The Roll odds listed above are confirmed planning values.

### V2.0 headline
**NEW YEAR EVENT • 60 NEW BRAINROTS • 7 RARITIES • ROLL LEVEL 8 • AUTO ROLL**
