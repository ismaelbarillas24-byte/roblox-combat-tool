# Roblox Combat Tool

A free, drop-in combat Tool for Roblox: battlegrounds-style punches with combos, blocking, guard breaks, hit stun and knockback. Every hit is decided on the server, so exploiters can't fake damage or spam attacks.

Drag it into your game and press Play. No setup, no animations needed.

## Features

- **4-hit combos** with a heavier finisher that knocks people back
- **Blocking** that cuts damage by 80%, works only from the front, and breaks on a finisher
- **Hit stun:** getting hit slows you and cancels your own punch mid-swing
- **Server-checked:** cooldowns, hitboxes, range and damage all run on the server
- **Works everywhere:** mouse, mobile (tap plus an on-screen Block button) and gamepad
- **R6 and R15**, with built-in punches when you have no animations yet
- Hits players **and** NPCs, respects teams, ForceFields and KO credit (`creator` tag)
- **One settings file** for damage, speed, range, combo length and more
- **Hooks** to plug in your own systems (safe zones, stats, special moves)

## Install (1 minute)

1. Download **[CombatTool.rbxmx](CombatTool.rbxmx)** (open it, then click the download button).
2. In Roblox Studio, right-click **StarterPack** → **Insert from File…** and pick the file. Dragging the file into Studio and moving it into StarterPack works too.
3. Press **Play**.

To test on a dummy: **Avatar** tab → **Rig Builder** → pick any rig. Then punch it.

## Controls

| Action | PC | Mobile | Gamepad |
| --- | --- | --- | --- |
| Attack | Click | Tap | R2 |
| Block (hold) | F | Block button | L2 |

## Settings

Open **CombatTool → Config** in Studio. The main ones:

| Setting | Default | What it does |
| --- | --- | --- |
| `Damage` | 8 | Damage for a normal hit |
| `FinisherDamage` | 14 | Damage for the last hit of a combo |
| `ComboLength` | 4 | Hits in a full combo |
| `AttackCooldown` | 0.38 | Seconds between hits |
| `ComboEndCooldown` | 1.2 | Rest after a full combo |
| `HitboxSize` | 5, 6, 6 | Size of the hit area in front of you |
| `HitStun` | 0.45 | How long a hit slows the target |
| `FinisherKnockback` | 55 | How hard the finisher sends people flying |
| `BlockDamageMultiplier` | 0.2 | Share of damage that gets through a block |
| `FriendlyFire` | false | Whether teammates can hit each other |
| `HitNPCs` | true | Whether dummies and enemies can be hit |

### Animations and sounds

Paste your asset IDs into `Config.Animations.Combo` (one per hit), `Config.Animations.Block`, and the sound settings. Animations only play in your game if you or your group own them. With no combo animations set, the tool uses its built-in punches.

```lua
Config.Animations = {
	Combo = { "rbxassetid://111", "rbxassetid://222", "rbxassetid://333", "rbxassetid://444" },
	Block = "rbxassetid://555",
}
```

## Hooks

Both hooks run on the server, in `Config`.

```lua
-- No fighting in the lobby
function Config.CanHit(attackerPlayer, targetHumanoid)
	local root = targetHumanoid.Parent:FindFirstChild("HumanoidRootPart")
	return not (root and root.Position.Y > 500)
end

-- Give the attacker a point for every finisher
function Config.OnHit(attackerPlayer, targetHumanoid, info)
	if info.finisher then
		local stats = attackerPlayer:FindFirstChild("leaderstats")
		if stats and stats:FindFirstChild("Finishers") then
			stats.Finishers.Value += 1
		end
	end
end
```

`info` has `damage`, `combo`, `finisher`, `blocked` and `guardBreak`.

## Attributes other scripts can read

The tool sets these on the **Humanoid**, so your UI, abilities and other weapons can react:

| Attribute | Type | Meaning |
| --- | --- | --- |
| `CombatStunned` | boolean | Currently stunned |
| `CombatBlocking` | boolean | Currently blocking |

While someone is stunned or blocking, the tool lowers their `WalkSpeed` and puts it back afterwards. If you also change `WalkSpeed` in a sprint script, do it when neither attribute is true.

## How it's built

```
CombatTool (Tool)
├── Config   ModuleScript   settings and hooks, shared by client and server
├── Client   LocalScript    input and animations, plays instantly
├── Server   Script         cooldowns, hitbox, damage, block, stun, knockback
└── Remote   RemoteEvent    client asks to "Attack" or "Block"
```

The client only *asks*. The server checks that you're holding the tool, alive, not stunned and off cooldown, then builds the hitbox from your real position.

### Working from source

The Luau source lives in `src/`. Either:

- **Rojo:** `rojo build -o CombatTool.rbxm` (uses `default.project.json`), or
- **No tools:** `python3 build_model.py` rebuilds `CombatTool.rbxmx`.

## License

MIT. Use it in any game, free or paid. Credit is appreciated but not required.

Made by Netmask.
