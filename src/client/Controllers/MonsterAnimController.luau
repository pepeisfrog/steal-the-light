-- MonsterAnimController (ModuleScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Controllers > MonsterAnimController
--
-- Animates code-built monsters on each player's screen (visual only).
-- Crawler legs skitter faster the faster it moves, and twitch when it's standing still.
-- Only animates monsters near the player, to save performance.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MonsterAnimController = {}

local ANIMATE_DISTANCE = 150

local tracked = {} -- [Model] = { root, legs = { {joint, phase} }, clock }

local function track(model)
	if tracked[model] or not model:IsA("Model") then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end

	local legs = {}
	for _, joint in root:GetChildren() do
		if joint:IsA("Motor6D") and joint.Name:match("^Leg") then
			table.insert(legs, { joint = joint, phase = joint:GetAttribute("Phase") or 0 })
		end
	end
	if #legs == 0 then
		return -- custom model without code legs; nothing to animate here
	end

	tracked[model] = { root = root, legs = legs, clock = math.random() * 10 }
end

local function step(dt)
	local character = Players.LocalPlayer.Character
	local myRoot = character and character:FindFirstChild("HumanoidRootPart")

	for model, entry in tracked do
		if not model.Parent then
			tracked[model] = nil
			continue
		end
		if myRoot and (entry.root.Position - myRoot.Position).Magnitude > ANIMATE_DISTANCE then
			continue
		end

		local velocity = entry.root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local moving = speed > 1

		-- Fast skitter while moving; small creepy twitch while idle.
		entry.clock += dt * (moving and (6 + speed * 0.8) or 3)
		local swing = moving and 0.5 or 0.12

		for _, leg in entry.legs do
			local t = entry.clock + leg.phase
			leg.joint.Transform = CFrame.Angles(math.sin(t * 2) * swing * 0.6, math.sin(t) * swing, 0)
		end
	end
end

function MonsterAnimController:Start()
	local folder = workspace:WaitForChild("Monsters")
	for _, model in folder:GetChildren() do
		task.spawn(track, model)
	end
	folder.ChildAdded:Connect(function(model)
		task.spawn(track, model)
	end)

	RunService.RenderStepped:Connect(step)
end

return MonsterAnimController
