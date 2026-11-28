-- PlayerService (ModuleScript)
-- Studio location: ServerScriptService > Server > Services > PlayerService
--
-- Tracks players joining and leaving, and confirms each player's client
-- scripts loaded. Later phases build base assignment and saving on top of this.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PlayerService = {}

local readyPlayers = {}

local function onPlayerAdded(player)
	print(("[PlayerService] %s joined"):format(player.Name))
end

function PlayerService:Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Catch anyone who joined before this service started (common in Studio testing).
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		readyPlayers[player] = nil
		print(("[PlayerService] %s left"):format(player.Name))
	end)

	Remotes.Event("ClientReady").OnServerEvent:Connect(function(player)
		-- Only accept this once per player, so spamming it does nothing.
		if readyPlayers[player] then
			return
		end
		readyPlayers[player] = true
		print(("[PlayerService] %s's client is ready"):format(player.Name))
	end)
end

function PlayerService:IsReady(player)
	return readyPlayers[player] == true
end

return PlayerService
