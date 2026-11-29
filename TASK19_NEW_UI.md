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
- Bag opens the new **BagMain** screen. On mobile, its items use equal-sized square cards in a six-column grid (1–6, then 7–12, and so on).
- BagMain and SellMain use a more compact mobile window size. The **SELL** button opens **SellMain**, with a Back button returning to BagMain.
- Bag item selection still calls the existing SelectBrainrot remote; Sell 1 / Sell All call the existing SellBrainrot RemoteFunction. SellMain keeps clear vertical sale rows with separate Sell 1 and Sell All actions.
- The previous InventoryPanel is hidden, not deleted. The new BagMain and SellMain use the same BrainrotInventory data.
- Existing gameplay services, sale validation, player data, and DataStore are not reset or replaced.
- Retired TASK 17 and experimental HUD controllers are deleted by the TASK 19 installer so they cannot override or duplicate the new layout.
- The previous Garden HUDContainer is hidden; its existing script is preserved.

## Cleanup
- The old Garden Overview, Collection, and Daily Rewards toggle buttons are no longer created; the TASK 19 HUD buttons open their panels through BindableEvents.
- Removed retired LocalScripts: `LuckyBrainrot_MobileUIController`, `GardenHUDClient`, `LuckyBrainrot_MainUIClient`, `LuckyBrainrot_ResponsiveUIController`, `LuckyBrainrot_HUDContainerOnlyFix`, and `LuckyBrainrot_HUDContainer_BottomPosition`.
- Removed the old `InventoryPanel`, `InventoryToggle`, and hidden `HUDContainer`; the new BagMain, SellMain, and StatsPanel replace them.
- Kept active Garden Overview, Collection, Daily Rewards, Upgrade, Roll, economy, garden placement, and player-data systems.
- The TASK 17 installer remains as historical setup documentation; do not rerun it after TASK 19.

- Fixed Garden, Book, and Daily HUD actions to use `BindableEvent` requests; no LocalScript calls `GuiButton:Activate()`.
- The cleanup installer removes only the retired duplicate HUD controllers; active panel/gameplay LocalScripts remain.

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
