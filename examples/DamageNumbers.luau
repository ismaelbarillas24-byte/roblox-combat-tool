--[[
	Damage numbers: a number pops up over the target on every hit.
	White for normal hits, orange for finishers, grey for blocked hits and
	"GUARD BREAK" when a block is broken.

	Open CombatTool -> Config and replace the Config.OnHit function at the
	bottom with the code below.
]]

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

function Config.OnHit(attackerPlayer, targetHumanoid, info)
	local head = targetHumanoid.Parent:FindFirstChild("Head")
	if not head then
		return
	end

	local text = tostring(math.floor(info.damage + 0.5))
	local color = Color3.fromRGB(255, 255, 255)
	if info.guardBreak then
		text = "GUARD BREAK " .. text
		color = Color3.fromRGB(255, 80, 80)
	elseif info.blocked then
		color = Color3.fromRGB(170, 170, 170)
	elseif info.finisher then
		color = Color3.fromRGB(255, 170, 40)
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 50)
	gui.StudsOffset = Vector3.new(math.random(-10, 10) / 10, 2, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	gui.Parent = head

	local tweenInfo = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, tweenInfo, { StudsOffset = gui.StudsOffset + Vector3.new(0, 2, 0) }):Play()
	TweenService:Create(label, tweenInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(gui, 0.8)
end
