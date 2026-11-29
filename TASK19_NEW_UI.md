# TASK 19 — New UI

Applies to the **main LuckyBrainrot game**, not the separate New Experience.

## Design

- Garden and Book: middle-left.
- Bag and Daily: middle-right.
- Upgrade: right side.
- Luck: top-right.
- Money, Income, Garden Slots: bottom-left.
- Roll: bottom-center.
- Responsive phone / tablet / PC layout.
- Colored buttons and visible borders, avoiding a plain black HUD.

## Preservation

- Reuses the existing Garden, Inventory, Collection, Daily Rewards, Upgrade, and Roll GUI panels.
- The existing action toggles are called by the new MainUI buttons; panel LocalScripts remain intact.
- Existing gameplay services, player data, and DataStore are not reset or replaced.
- Old mobile/position controllers are disabled (not deleted) so they cannot override the new layout.
- The previous Garden HUDContainer is hidden; its existing script is preserved.

## Installation

Run `Installers/LuckyBrainrot_TASK19_NewUI_CommandBar.lua` in Roblox Studio **Edit Mode** using View → Command Bar.

## Roblox Studio verification

1. Garden button opens and closes Garden Overview.
2. Book button opens Collection and refreshes its progress.
3. Bag button opens Inventory and selection / Sell 1 / Sell All still work.
4. Daily button opens Daily Rewards and Claim still works.
5. Upgrade opens the existing Upgrade panel and Close hides it.
6. Roll remains at bottom-center and still awards a Brainrot.
7. Money, Income, Garden Slots, and Luck update live.
8. Phone, tablet, and PC positions do not overlap.
9. Respawning does not duplicate buttons or panels.
