--[[
	CombatTool server
	The server decides every hit: cooldowns, hitboxes, damage, block, stun and
	knockback all run here, so exploiters can't fake damage or spam attacks.
]]

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local tool = script.Parent
local Config = require(tool:WaitForChild("Config"))
local remote = tool:WaitForChild("Remote")

local NETWORK_LEEWAY = 0.05 -- small allowance for lag between client and server

local combo = 0
local lastAttack = -math.huge
local busyUntil = 0
local equippedHumanoid = nil

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

-- Helpers ------------------------------------------------------------------

local function getOwner()
	local character = tool.Parent
	if not character or not character:IsA("Model") then
		return nil
	end
	local player = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not player or not humanoid or not root or humanoid.Health <= 0 then
		return nil
	end
	return player, character, humanoid, root
end

local function isStunned(humanoid)
	return (humanoid:GetAttribute("CombatStunnedUntil") or 0) > os.clock()
end

local function flatDirection(fromPart, toPart)
	local d = toPart.Position - fromPart.Position
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude < 0.01 then
		local look = fromPart.CFrame.LookVector
		d = Vector3.new(look.X, 0, look.Z)
	end
	return d.Unit
end

local function playSound(id, parent)
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.8
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 3)
end

local function flash(model)
	if not Config.HitHighlight then
		return
	end
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Config.HighlightColor
	highlight.FillTransparency = 0.45
	highlight.OutlineTransparency = 1
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	Debris:AddItem(highlight, 0.15)
end

-- Classic "creator" tag, so kill feeds and leaderboards know who got the KO.
local function tagHumanoid(humanoid, player)
	local old = humanoid:FindFirstChild("creator")
	if old then
		old:Destroy()
	end
	local tag = Instance.new("ObjectValue")
	tag.Name = "creator"
	tag.Value = player
	tag.Parent = humanoid
	Debris:AddItem(tag, 3)
end

-- Walk speed: stun and block both slow you down; the slowest one wins and the
-- original speed comes back when both are over.
local function rememberBaseSpeed(humanoid)
	if humanoid:GetAttribute("CombatBaseSpeed") == nil then
		humanoid:SetAttribute("CombatBaseSpeed", humanoid.WalkSpeed)
	end
end

local function updateSpeed(humanoid)
	local base = humanoid:GetAttribute("CombatBaseSpeed")
	if base == nil then
		return
	end
	local speed = base
	if humanoid:GetAttribute("CombatBlocking") then
		speed = math.min(speed, Config.BlockWalkSpeed)
	end
	if isStunned(humanoid) then
		speed = math.min(speed, Config.StunWalkSpeed)
	end
	humanoid.WalkSpeed = speed
	if speed == base then
		humanoid:SetAttribute("CombatBaseSpeed", nil)
	end
end

local function setBlocking(humanoid, on)
	if on then
		rememberBaseSpeed(humanoid)
	end
	humanoid:SetAttribute("CombatBlocking", on)
	updateSpeed(humanoid)
end

local function stun(humanoid, duration)
	rememberBaseSpeed(humanoid)
	local untilTime = math.max(humanoid:GetAttribute("CombatStunnedUntil") or 0, os.clock() + duration)
	humanoid:SetAttribute("CombatStunnedUntil", untilTime)
	humanoid:SetAttribute("CombatStunned", true)
	updateSpeed(humanoid)
	task.delay(duration + 0.02, function()
		if humanoid.Parent and not isStunned(humanoid) then
			humanoid:SetAttribute("CombatStunned", false)
			updateSpeed(humanoid)
		end
	end)
end

local function knockback(root, direction)
	local attachment = Instance.new("Attachment")
	attachment.Name = "CombatKnockback"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.MaxForce = math.huge
	velocity.VectorVelocity = direction * Config.FinisherKnockback + Vector3.new(0, Config.FinisherLift, 0)
	velocity.Parent = root
	Debris:AddItem(velocity, 0.18)
	Debris:AddItem(attachment, 0.18)
end

-- Built-in punches, used when no combo animations are set in Config.
local baseC0 = setmetatable({}, { __mode = "k" })

local function punchPose(character, comboIndex)
	local right = comboIndex % 2 == 1
	local joint, rotation
	local torso = character:FindFirstChild("Torso")
	if torso then -- R6
		joint = torso:FindFirstChild(right and "Right Shoulder" or "Left Shoulder")
		rotation = CFrame.Angles(0, 0, math.rad(right and 90 or -90))
	else -- R15
		local arm = character:FindFirstChild(right and "RightUpperArm" or "LeftUpperArm")
		joint = arm and arm:FindFirstChild(right and "RightShoulder" or "LeftShoulder")
		rotation = CFrame.Angles(math.rad(90), 0, 0)
	end
	if not joint or not joint:IsA("Motor6D") then
		return
	end
	local rest = baseC0[joint] or joint.C0
	baseC0[joint] = rest
	TweenService:Create(joint, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = rest * rotation }):Play()
	task.delay(0.15, function()
		if joint.Parent then
			TweenService:Create(joint, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { C0 = rest }):Play()
		end
	end)
end

-- Hits ---------------------------------------------------------------------

-- Config.ShowHitbox draws each hitbox for a moment, to help you tune its size.
local function showHitbox(center)
	if not Config.ShowHitbox then
		return
	end
	local part = Instance.new("Part")
	part.Name = "CombatHitbox"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.ForceField
	part.Color = Color3.fromRGB(255, 60, 60)
	part.Transparency = 0.4
	part.Size = Config.HitboxSize
	part.CFrame = center
	part.Parent = workspace
	Debris:AddItem(part, 0.2)
end

-- Runs one of your Config hooks; an error in it is reported instead of
-- breaking combat for everyone.
local function runHook(name, ...)
	local ok, result = pcall(Config[name], ...)
	if not ok then
		warn("[CombatTool] Config." .. name .. " errored: " .. tostring(result))
		return nil
	end
	return result
end

local function findTargets(character, root)
	overlapParams.FilterDescendantsInstances = { character }
	local center = root.CFrame * CFrame.new(0, 0, -Config.HitboxOffset)
	showHitbox(center)
	local parts = workspace:GetPartBoundsInBox(center, Config.HitboxSize, overlapParams)
	local seen, targets = {}, {}
	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		while model and not model:FindFirstChildOfClass("Humanoid") do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and not seen[model] then
			seen[model] = true
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local targetRoot = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if humanoid.Health > 0 and targetRoot then
				table.insert(targets, { model = model, humanoid = humanoid, root = targetRoot })
			end
		end
	end
	return targets
end

local function canHit(attacker, target)
	local targetPlayer = Players:GetPlayerFromCharacter(target.model)
	if targetPlayer then
		if targetPlayer == attacker then
			return false
		end
		if not Config.FriendlyFire and not attacker.Neutral and targetPlayer.Team == attacker.Team then
			return false
		end
	elseif not Config.HitNPCs then
		return false
	end
	if target.model:FindFirstChildOfClass("ForceField") then
		return false
	end
	return runHook("CanHit", attacker, target.humanoid) ~= false
end

local function isBlockingAgainst(target, attackerRoot)
	if not target.humanoid:GetAttribute("CombatBlocking") then
		return false
	end
	local toAttacker = flatDirection(target.root, attackerRoot)
	local look = target.root.CFrame.LookVector
	local facing = Vector3.new(look.X, 0, look.Z)
	if facing.Magnitude < 0.01 then
		return true
	end
	return facing.Unit:Dot(toAttacker) > 0 -- blocks only work from the front
end

local function hitTarget(attacker, attackerRoot, target, comboIndex, finisher)
	if not canHit(attacker, target) then
		return
	end
	local damage = finisher and Config.FinisherDamage or Config.Damage
	local blocked = Config.BlockEnabled and isBlockingAgainst(target, attackerRoot)
	local guardBreak = blocked and finisher and Config.FinisherBreaksBlock
	if blocked and not guardBreak then
		damage = damage * Config.BlockDamageMultiplier
	end

	tagHumanoid(target.humanoid, attacker)
	target.humanoid:TakeDamage(damage)

	if guardBreak then
		setBlocking(target.humanoid, false)
		stun(target.humanoid, Config.GuardBreakStun)
		flash(target.model)
		playSound(Config.HitSound, target.root)
	elseif blocked then
		playSound(Config.BlockSound, target.root)
	else
		stun(target.humanoid, Config.HitStun)
		if finisher then
			knockback(target.root, flatDirection(attackerRoot, target.root))
		end
		flash(target.model)
		playSound(Config.HitSound, target.root)
	end

	runHook("OnHit", attacker, target.humanoid, {
		damage = damage,
		combo = comboIndex,
		finisher = finisher,
		blocked = blocked and not guardBreak,
		guardBreak = guardBreak,
	})
end

local function attack(player)
	local owner, character, humanoid, root = getOwner()
	if owner ~= player then
		return
	end
	local now = os.clock()
	if now < busyUntil - NETWORK_LEEWAY then
		return
	end
	if humanoid:GetAttribute("CombatBlocking") or isStunned(humanoid) then
		return
	end

	if now - lastAttack > Config.ComboResetTime or combo >= Config.ComboLength then
		combo = 0
	end
	combo = combo + 1
	lastAttack = now
	local comboIndex = combo
	local finisher = comboIndex >= Config.ComboLength
	busyUntil = now + (finisher and Config.ComboEndCooldown or Config.AttackCooldown)

	if #Config.Animations.Combo == 0 then
		punchPose(character, comboIndex)
	end
	playSound(Config.SwingSound, root)

	task.delay(Config.HitDelay, function()
		local stillOwner, _, stillHumanoid, stillRoot = getOwner()
		if stillOwner ~= player or stillHumanoid ~= humanoid or isStunned(humanoid) then
			return -- unequipped, died, or got hit during the wind-up
		end
		for _, target in ipairs(findTargets(character, stillRoot)) do
			hitTarget(player, stillRoot, target, comboIndex, finisher)
		end
	end)
end

-- Events -------------------------------------------------------------------

remote.OnServerEvent:Connect(function(player, action, value)
	if action == "Attack" then
		attack(player)
	elseif action == "Block" then
		if not Config.BlockEnabled then
			return
		end
		local owner, _, humanoid = getOwner()
		if owner ~= player then
			return
		end
		local wantsBlock = value == true
		if wantsBlock and isStunned(humanoid) then
			return
		end
		equippedHumanoid = humanoid
		setBlocking(humanoid, wantsBlock)
	end
end)

tool.Equipped:Connect(function()
	local _, _, humanoid = getOwner()
	equippedHumanoid = humanoid
end)

tool.Unequipped:Connect(function()
	local humanoid = equippedHumanoid
	equippedHumanoid = nil
	if humanoid and humanoid.Parent and humanoid:GetAttribute("CombatBlocking") then
		setBlocking(humanoid, false)
	end
end)
