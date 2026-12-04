--[[
	KO leaderboard: adds a "KOs" column to the player list and counts every
	knockout made with the CombatTool (or any weapon that sets the classic
	"creator" tag).

	Put this in a new Script inside ServerScriptService.
]]

local Players = game:GetService("Players")

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Died:Connect(function()
		local tag = humanoid:FindFirstChild("creator")
		local killer = tag and tag.Value
		if killer and killer:IsA("Player") and killer ~= Players:GetPlayerFromCharacter(character) then
			local stats = killer:FindFirstChild("leaderstats")
			local kos = stats and stats:FindFirstChild("KOs")
			if kos then
				kos.Value += 1
			end
		end
	end)
end

local function onPlayerAdded(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local kos = Instance.new("IntValue")
	kos.Name = "KOs"
	kos.Parent = stats
	stats.Parent = player

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
