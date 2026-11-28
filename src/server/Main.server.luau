-- Main (Script)
-- Studio location: ServerScriptService > Server > Main
--
-- Starts every service in the Services folder.
-- Each service is a ModuleScript that can have two functions:
--   :Init(services)  runs first, for setup. Don't talk to other services yet.
--   :Start()         runs after every service has finished Init.
-- You never need to edit this file to add a service. Just drop a new
-- ModuleScript into Services and it gets loaded automatically.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

-- Remotes must exist before any client script asks for them.
Remotes.Setup()

local servicesFolder = script.Parent:FindFirstChild("Services")
local services = {}

-- 1. Load every service module.
for _, module in (servicesFolder and servicesFolder:GetChildren() or {}) do
	if module:IsA("ModuleScript") then
		local ok, result = pcall(require, module)
		if ok then
			services[module.Name] = result
		else
			warn(("[Server] Failed to load service '%s': %s"):format(module.Name, tostring(result)))
		end
	end
end

-- 2. Init every service.
for name, service in services do
	if type(service.Init) == "function" then
		local ok, err = pcall(service.Init, service, services)
		if not ok then
			warn(("[Server] %s:Init() failed: %s"):format(name, tostring(err)))
		end
	end
end

-- 3. Start every service.
local count = 0
for name, service in services do
	count += 1
	if type(service.Start) == "function" then
		task.spawn(function()
			local ok, err = pcall(service.Start, service)
			if not ok then
				warn(("[Server] %s:Start() failed: %s"):format(name, tostring(err)))
			end
		end)
	end
	if GameConfig.Debug then
		print(("[Server] Started %s"):format(name))
	end
end

print(("[Server] Steal the Light v%s running with %d service(s)"):format(GameConfig.Version, count))
