--[[
	CombatTool client
	Reads input and plays animations right away so combat feels instant.
	It only asks the server to attack or block; the server decides every hit.

	Controls: click or tap to attack (R2 on gamepad).
	Hold F to block (L2 on gamepad, or the Block button on mobile).
]]

local ContextActionService = game:GetService("ContextActionService")

local tool = script.Parent
local Config = require(tool:WaitForChild("Config"))
local remote = tool:WaitForChild("Remote")

local BLOCK_ACTION = "CombatToolBlock"

local combo = 0
local lastAttack = -math.huge
local busyUntil = 0
local blocking = false

local humanoid = nil
local comboTracks = {}
local blockTrack = nil
local blockWatcher = nil

local function loadAnimation(animator, id, looped)
	if not id or id == "" then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok then
		warn("[CombatTool] Couldn't load animation " .. id .. ": " .. tostring(track))
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = looped
	return track
end

local function loadAnimations()
	comboTracks = {}
	blockTrack = nil
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for _, id in ipairs(Config.Animations.Combo) do
		local track = loadAnimation(animator, id, false)
		if track then
			table.insert(comboTracks, track)
		end
	end
	blockTrack = loadAnimation(animator, Config.Animations.Block, true)
end

local function setBlock(on)
	if not Config.BlockEnabled or on == blocking then
		return
	end
	if on and humanoid and humanoid:GetAttribute("CombatStunned") then
		return
	end
	blocking = on
	remote:FireServer("Block", on)
	if blockTrack then
		if on then
			blockTrack:Play(0.1)
		else
			blockTrack:Stop(0.1)
		end
	end
end

local function onBlockInput(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setBlock(true)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		setBlock(false)
	end
	return Enum.ContextActionResult.Sink
end

tool.Activated:Connect(function()
	local now = os.clock()
	if now < busyUntil or blocking then
		return
	end
	if humanoid and humanoid:GetAttribute("CombatStunned") then
		return
	end

	-- Same combo rules as the server, so the right animation plays instantly.
	if now - lastAttack > Config.ComboResetTime or combo >= Config.ComboLength then
		combo = 0
	end
	combo = combo + 1
	lastAttack = now
	local finisher = combo >= Config.ComboLength
	busyUntil = now + (finisher and Config.ComboEndCooldown or Config.AttackCooldown)

	if #comboTracks > 0 then
		comboTracks[(combo - 1) % #comboTracks + 1]:Play(0.05)
	end
	remote:FireServer("Attack")
end)

tool.Equipped:Connect(function()
	local character = tool.Parent
	humanoid = character and character:FindFirstChildOfClass("Humanoid")
	loadAnimations()

	if Config.BlockEnabled then
		ContextActionService:BindAction(BLOCK_ACTION, onBlockInput, true, Enum.KeyCode.F, Enum.KeyCode.ButtonL2)
		ContextActionService:SetTitle(BLOCK_ACTION, "Block")
	end

	-- The server can drop your block (a guard break), so follow its lead.
	if humanoid then
		blockWatcher = humanoid:GetAttributeChangedSignal("CombatBlocking"):Connect(function()
			if blocking and not humanoid:GetAttribute("CombatBlocking") then
				blocking = false
				if blockTrack then
					blockTrack:Stop(0.1)
				end
			end
		end)
	end
end)

tool.Unequipped:Connect(function()
	setBlock(false)
	ContextActionService:UnbindAction(BLOCK_ACTION)
	if blockWatcher then
		blockWatcher:Disconnect()
		blockWatcher = nil
	end
	for _, track in ipairs(comboTracks) do
		track:Stop(0.1)
	end
end)
