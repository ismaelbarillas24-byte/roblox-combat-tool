# Examples

Copy-paste recipes for common things people add to a combat game. Each one is a single file with instructions at the top.

| File | What it does | Where it goes |
| --- | --- | --- |
| [SafeZones.luau](SafeZones.luau) | No fighting inside parts tagged `SafeZone` | Replace `Config.CanHit` |
| [DamageNumbers.luau](DamageNumbers.luau) | Floating damage numbers over whoever gets hit | Replace `Config.OnHit` |
| [KOLeaderboard.server.luau](KOLeaderboard.server.luau) | Adds a **KOs** column to the player list | New Script in ServerScriptService |
| [StunIndicator.client.luau](StunIndicator.client.luau) | Shows "STUNNED" and "BLOCKING" on your screen | New LocalScript in StarterPlayerScripts |

To use both a `CanHit` and an `OnHit` recipe, paste each one over the matching function at the bottom of **CombatTool → Config**.
