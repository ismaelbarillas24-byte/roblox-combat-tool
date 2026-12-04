--[[
	Stun indicator: shows "STUNNED" or "BLOCKING" near the bottom of your
	screen, using the attributes the CombatTool sets on your Humanoid.
	A good starting point for your own combat UI.

	Put this in a new LocalScript inside StarterPlayer -> StarterPlayerScripts.
]]

local Players = game:GetService("Players")

local player = Players.LocalPlayer

local screen = Instance.new("ScreenGui")
screen.Name = "CombatStatus"
screen.ResetOnSpawn = false

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 1)
label.Position = UDim2.new(0.5, 0, 1, -110)
label.Size = UDim2.fromOffset(240, 36)
label.BackgroundTransparency = 1
label.Font = Enum.Font.GothamBlack
label.TextSize = 28
label.TextStrokeTransparency = 0.4
label.Visible = false
label.Parent = screen
screen.Parent = player:WaitForChild("PlayerGui")

local function watch(character)
	local humanoid = character:WaitForChild("Humanoid")
	local function refresh()
		if humanoid:GetAttribute("CombatStunned") then
			label.Text = "STUNNED"
			label.TextColor3 = Color3.fromRGB(255, 90, 90)
			label.Visible = true
		elseif humanoid:GetAttribute("CombatBlocking") then
			label.Text = "BLOCKING"
			label.TextColor3 = Color3.fromRGB(120, 190, 255)
			label.Visible = true
		else
			label.Visible = false
		end
	end
	humanoid:GetAttributeChangedSignal("CombatStunned"):Connect(refresh)
	humanoid:GetAttributeChangedSignal("CombatBlocking"):Connect(refresh)
	refresh()
end

player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end
