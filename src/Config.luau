--[[
	CombatTool v1.1.0 settings
	Change these numbers to tune how the fighting feels. Both the server and
	the client read this file, so you only ever edit it here.
]]

local Config = {}

-- Attacks ------------------------------------------------------------------

Config.Damage = 8 -- damage for a normal hit
Config.FinisherDamage = 14 -- damage for the last hit of a combo
Config.ComboLength = 4 -- hits in a full combo
Config.AttackCooldown = 0.38 -- seconds between hits
Config.ComboResetTime = 1.1 -- wait this long and the combo starts over
Config.ComboEndCooldown = 1.2 -- rest after a full combo
Config.HitDelay = 0.12 -- wind-up before the hit lands (getting hit cancels it)

-- Hitbox: a box in front of the player, in studs
Config.HitboxSize = Vector3.new(5, 6, 6) -- width, height, depth
Config.HitboxOffset = 3.5 -- how far in front of the player the box sits
Config.ShowHitbox = false -- true = flash each hitbox in red while you tune it

-- What a hit does ----------------------------------------------------------

Config.HitStun = 0.45 -- seconds a hit target is slowed and can't attack
Config.StunWalkSpeed = 4
Config.FinisherKnockback = 55 -- studs per second
Config.FinisherLift = 18 -- upward push on the finisher

-- Blocking (hold F, L2 on gamepad, or the Block button on mobile) ----------

Config.BlockEnabled = true
Config.BlockDamageMultiplier = 0.2 -- blocked hits deal 20% damage, no stun
Config.BlockWalkSpeed = 8
Config.FinisherBreaksBlock = true -- a finisher on a blocker breaks their guard
Config.GuardBreakStun = 1.2

-- Who can be hit -----------------------------------------------------------

Config.HitNPCs = true -- anything with a Humanoid, like dummies and enemies
Config.FriendlyFire = false -- false = can't hit players on your own team

-- Looks and sounds (all optional) ------------------------------------------
-- Paste asset IDs like "rbxassetid://1234567890". Animations must be owned by
-- you or your group to play in your game. With no combo animations set, the
-- tool uses built-in punches that work on R6 and R15.

Config.Animations = {
	Combo = {}, -- one ID per hit, e.g. { "rbxassetid://1", "rbxassetid://2" }
	Block = "", -- looped while blocking
}

Config.SwingSound = ""
Config.HitSound = ""
Config.BlockSound = ""

Config.HitHighlight = true -- quick red flash on the target
Config.HighlightColor = Color3.fromRGB(255, 70, 70)

-- Hooks for your own systems (run on the server) ----------------------------

-- Return false to stop a hit, e.g. for safe zones or your own team logic.
function Config.CanHit(attackerPlayer, targetHumanoid)
	return true
end

-- Runs after every landed hit. info has: damage, combo, finisher, blocked, guardBreak
function Config.OnHit(attackerPlayer, targetHumanoid, info) end

return Config
