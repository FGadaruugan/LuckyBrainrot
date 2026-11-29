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

- Garden, Collection, Daily Rewards, Upgrade, and Roll keep their existing gameplay systems.
- Bag opens the new **BagMain** screen. The **SELL** button opens **SellMain**, with a Back button returning to BagMain.
- Bag item selection still calls the existing SelectBrainrot remote; Sell 1 / Sell All call the existing SellBrainrot RemoteFunction.
- The previous InventoryPanel is hidden, not deleted. The new BagMain and SellMain use the same BrainrotInventory data.
- Existing gameplay services, sale validation, player data, and DataStore are not reset or replaced.
- Old mobile/position controllers are disabled (not deleted) so they cannot override the new layout.
- The previous Garden HUDContainer is hidden; its existing script is preserved.

## Installation

Run `Installers/LuckyBrainrot_TASK19_NewUI_CommandBar.lua` in Roblox Studio **Edit Mode** using View → Command Bar.

## Roblox Studio verification

1. Garden button opens and closes Garden Overview.
2. Book button opens Collection and refreshes its progress.
3. Bag button opens BagMain; its SELL button opens SellMain; Back returns to BagMain.
4. Bag item selection still works, and Sell 1 / Sell All still use the existing server sale service.
5. Daily button opens Daily Rewards and Claim still works.
6. Upgrade opens the existing Upgrade panel and Close hides it.
7. Roll remains at bottom-center and still awards a Brainrot.
8. Money, Income, Garden Slots, and Luck update live.
9. Phone, tablet, and PC positions do not overlap.
10. Respawning does not duplicate buttons or panels.
