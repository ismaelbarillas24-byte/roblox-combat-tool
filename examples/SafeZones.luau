--[[
	Safe zones: nobody inside a safe zone can hit or be hit.

	1. Make a Part that covers your lobby. Set Anchored = true,
	   CanCollide = false and Transparency = 1.
	2. With the part selected, open the Properties window, scroll to Tags
	   and add the tag  SafeZone
	3. Open CombatTool -> Config and replace the Config.CanHit function at the
	   bottom with the code below.
]]

local CollectionService = game:GetService("CollectionService")

local function isInSafeZone(position)
	for _, zone in ipairs(CollectionService:GetTagged("SafeZone")) do
		if zone:IsA("BasePart") then
			local localPos = zone.CFrame:PointToObjectSpace(position)
			local half = zone.Size / 2
			if math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

function Config.CanHit(attackerPlayer, targetHumanoid)
	local attackerRoot = attackerPlayer.Character and attackerPlayer.Character:FindFirstChild("HumanoidRootPart")
	local targetRoot = targetHumanoid.Parent:FindFirstChild("HumanoidRootPart")
	if attackerRoot and isInSafeZone(attackerRoot.Position) then
		return false
	end
	if targetRoot and isInSafeZone(targetRoot.Position) then
		return false
	end
	return true
end
