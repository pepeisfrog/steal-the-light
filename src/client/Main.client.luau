-- Main (LocalScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Main
--
-- Starts every controller in the Controllers folder. Works the same way
-- as the server Main script: :Init(controllers), then :Start().
-- Controllers handle what the player sees and presses (lighting, HUD,
-- prompts). They never decide game outcomes. The server does that.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

-- Git can't store empty folders, so Controllers may not exist until we
-- add our first controller. Missing just means "no controllers yet".
local controllersFolder = script.Parent:FindFirstChild("Controllers")
local controllers = {}

for _, module in (controllersFolder and controllersFolder:GetChildren() or {}) do
	if module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			controllers[module.Name] = result
		else
			warn(("[Client] Failed to load controller '%s': %s"):format(module.Name, tostring(result)))
		end
	end
end

for name, controller in controllers do
	if type(controller.Init) == "function" then
		local ok, err = pcall(controller.Init, controller, controllers)
		if not ok then
			warn(("[Client] %s:Init() failed: %s"):format(name, tostring(err)))
		end
	end
end

local count = 0
for name, controller in controllers do
	count += 1
	if type(controller.Start) == "function" then
		task.spawn(function()
			local ok, err = pcall(controller.Start, controller)
			if not ok then
				warn(("[Client] %s:Start() failed: %s"):format(name, tostring(err)))
			end
		end)
	end
end

-- Tell the server this client finished loading.
Remotes.Event("ClientReady"):FireServer()

if GameConfig.Debug then
	print(("[Client] Ready with %d controller(s)"):format(count))
end
