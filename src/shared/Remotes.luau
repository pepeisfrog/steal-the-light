-- Remotes (ModuleScript)
-- Studio location: ReplicatedStorage > Shared > Remotes
--
-- Every RemoteEvent and RemoteFunction in the game is listed here.
-- The server creates them automatically when the game starts, so you
-- never have to make them by hand in Studio.
--
-- Usage (server or client):
--   local Remotes = require(ReplicatedStorage.Shared.Remotes)
--   Remotes.Event("ClientReady"):FireServer()
--
-- Security reminder: anything a client sends through these can be faked
-- by an exploiter. The server must always check it.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "Remotes"
local WAIT_TIMEOUT = 30

-- Add new names here as each phase needs them.
local EVENT_NAMES = {
	"ClientReady", -- client -> server: "my scripts finished loading"
	"SprintInput", -- client -> server: true when sprint is held, false when released
}

local FUNCTION_NAMES = {
	-- none yet
}

local Remotes = {}

local isServer = RunService:IsServer()
local folder = nil

local function getFolder()
	if folder then
		return folder
	end

	if isServer then
		folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
	else
		folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, WAIT_TIMEOUT)
		assert(folder, "[Remotes] Timed out waiting for the Remotes folder. Is the server Main script running?")
	end

	return folder
end

local function create(className, names)
	local parent = getFolder()
	for _, name in names do
		if not parent:FindFirstChild(name) then
			local remote = Instance.new(className)
			remote.Name = name
			remote.Parent = parent
		end
	end
end

local function fetch(name, list, kind)
	assert(table.find(list, name), ("[Remotes] Unknown remote %s '%s'. Add it to the list in Remotes."):format(kind, name))

	local parent = getFolder()
	if isServer then
		return parent:FindFirstChild(name)
	end

	local remote = parent:WaitForChild(name, WAIT_TIMEOUT)
	assert(remote, ("[Remotes] Timed out waiting for remote %s '%s'."):format(kind, name))
	return remote
end

-- Server only. Called once by the server Main script before anything else.
function Remotes.Setup()
	assert(isServer, "[Remotes] Setup can only be called on the server.")
	create("RemoteEvent", EVENT_NAMES)
	create("RemoteFunction", FUNCTION_NAMES)
end

function Remotes.Event(name)
	return fetch(name, EVENT_NAMES, "event")
end

function Remotes.Function(name)
	return fetch(name, FUNCTION_NAMES, "function")
end

return Remotes
