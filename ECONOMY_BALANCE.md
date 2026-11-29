# TASK 18 — Economy & Game Balance

Applies to the **main LuckyBrainrot game**.

## Balance decisions

- Brainrot rarity odds, passive income rates, Luck levels, 5-second roll cooldown, and the seven-day daily rewards are preserved.
- Roll upgrade costs are now **$5,000 / $50,000 / $500,000** instead of $5,000 / $100,000 / $2,000,000. This keeps the first upgrade familiar while reducing the steep later-level grind.
- Instant sale values are now **15 seconds of the Brainrot's passive income**, up from 5 seconds:
  - Noobini Pizzanini: $15
  - Lirili Larila: $45
  - Brr Brr Patapim: $120
  - Tralalero Tralala: $300
  - Bombardiro Crocodilo: $900
  - Cappuccino Assassino: $3,000
  - Tung Tung Tung Sahur: $11,250
  - Trippi Troppi: $37,500
- Wallet balance is capped at **$9,000,000,000,000**. Loads, passive income, sale payouts, and daily cash rewards all use the same clamp/add functions.
- Roll cooldown is shared by server and client from one ReplicatedStorage ModuleScript.
- UI labels now say **BASE 1 in N** because Luck upgrades improve actual weighted chances; the listed odds are the base odds, not the upgraded final probability.
- Sale values are read from the same config by the server and Inventory UI. The SELL ALL button no longer shows an inventory-only estimate because the server also includes placed Garden copies.
- Selling is rejected before inventory/Garden changes if the full payout would exceed the wallet cap, so the player cannot lose Brainrots for a partial or zero sale payout.

## Files changed

- `ReplicatedStorage/LuckyBrainrot_EconomyConfig.lua`
- `ServerScriptService/LuckyBrainrot_RollService.lua`
- `ServerScriptService/LuckyBrainrot_SellService.lua`
- `ServerScriptService/LuckyBrainrot_MoneyService.lua`
- `ServerScriptService/LuckyBrainrot_PlayerDataService.lua`
- `ServerScriptService/LuckyBrainrot_DailyRewardService.lua`
- `StarterGui/LuckyBrainrot_InventoryGui/InventoryClient.client.lua`
- `StarterGui/LuckyBrainrot_RollGui/RollClient.client.lua`

## Install

Run `Installers/LuckyBrainrot_TASK18_CommandBar.lua` once in Roblox Studio **Edit Mode** using View → Command Bar. The installer updates the existing scripts in-place. It does not clear or migrate the DataStore.

## Verification still required in Roblox Studio

1. A player can roll and receives the same rarity distribution before/after at Luck 1.
2. Each Luck upgrade charges the values listed above and returns Luck 2x, 5x, then 10x.
3. Inventory shows the same sale price that the server awards.
4. Selling inventory and deployed Brainrots pays correctly and updates Garden slots.
5. Passive income and Day 1–7 cash rewards never push Money beyond the wallet cap.
6. Existing player data, Garden restore, and Daily Reward streaks still load and save.
