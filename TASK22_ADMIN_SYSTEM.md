# TASK 22 — Admin System (Initial)

Applies to the MAIN LuckyBrainrot game.

## Roles
- **Super Admin:** UserId `8464145260`. Full Admin action permissions.
- **Small Admin:** no UserIds assigned yet. Read-only lookup access when IDs are added; action permissions must be explicitly approved before expansion.

The server determines roles from UserIds. Client-side role visibility is display-only and never grants permission.

## Initial features
- Search by Roblox username or UserId.
- Online profile reads live values; offline profile reads the existing `LuckyBrainrot_PlayerData_v1` DataStore.
- A missing saved profile displays `PLAYER HAS NEVER JOINED THIS GAME`. DataStore errors are reported separately and are not mislabeled as never joined.
- Money can be set, added, or removed for online players and saved offline profiles.
- WalkSpeed and JumpPower can be changed for online players and persist through respawn during the session.
- Ban, Unban, and Kick.
- Ban records are stored separately in `LuckyBrainrot_AdminBans_v1`; banned players are checked on join.
- Every action is validated on the server. Super Admin accounts are protected from Ban/Kick.

## Installation
Run `Installers/LuckyBrainrot_TASK22_AdminSystem_CommandBar.lua` in Studio Edit Mode, after TASK 19.

## Notes
- Offline Money updates only touch the existing profile's Money field; all other saved data is preserved.
- Small Admin is read-only until its allowed actions are defined.
- Roblox Studio testing is required after installation, with API Services enabled for DataStore testing.
