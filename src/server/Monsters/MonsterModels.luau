-- MonsterModels (ModuleScript)
-- Studio location: ServerScriptService > Server > Monsters > MonsterModels
--
-- Builds monster models in code.
-- To use your own model instead, put a Model with the same name (e.g. "Crawler")
-- in ServerStorage > Monsters. It needs a Humanoid and a part named
-- HumanoidRootPart, and that part must be set as the model's PrimaryPart.

local ServerStorage = game:GetService("ServerStorage")

local MonsterModels = {}

local BODY_COLOR = Color3.fromRGB(24, 21, 28)
local LEG_COLOR = Color3.fromRGB(18, 16, 22)
local EYE_COLOR = Color3.fromRGB(255, 70, 50)

local function makePart(name, size, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CastShadow = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

-- Attach a decorative part rigidly to the root.
local function weldTo(root, part, offset, model)
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
end

local function roundShape(part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function buildCrawler()
	local model = Instance.new("Model")
	model.Name = "Crawler"

	-- Invisible physics body the Humanoid moves around. Faces -Z (forward).
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.6, 1, 3)
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(0, 1.1, 0)
	root.Parent = model
	model.PrimaryPart = root

	-- Body and head: squashed dark ovals
	local body = makePart("Body", Vector3.new(2.4, 1, 3), BODY_COLOR)
	roundShape(body)
	weldTo(root, body, CFrame.new(0, 0.15, 0.3), model)

	local head = makePart("Skull", Vector3.new(1.3, 0.8, 1.1), BODY_COLOR)
	roundShape(head)
	weldTo(root, head, CFrame.new(0, 0.1, -1.4), model)

	-- Glowing eyes
	for _, x in { -0.3, 0.3 } do
		local eye = makePart("Eye", Vector3.new(0.28, 0.28, 0.12), EYE_COLOR, Enum.Material.Neon)
		eye.CastShadow = false
		roundShape(eye)
		weldTo(root, eye, CFrame.new(x, 0.25, -1.92), model)
	end

	-- Six spindly legs on joints (Motor6D) so the client can animate them.
	local legLength = 1.8
	local index = 0
	for _, z in { -0.9, 0, 0.9 } do
		for _, side in { -1, 1 } do
			index += 1
			local leg = makePart("Leg" .. index, Vector3.new(0.22, 0.22, legLength), LEG_COLOR)
			leg.Parent = model

			local joint = Instance.new("Motor6D")
			joint.Name = "Leg" .. index
			joint.Part0 = root
			joint.Part1 = leg
			-- Point the leg out to the side and angle it down toward the ground.
			joint.C0 = CFrame.new(1.0 * side, -0.1, z)
				* CFrame.Angles(0, math.rad(90) * -side, 0)
				* CFrame.Angles(math.rad(-30), 0, 0)
			joint.C1 = CFrame.new(0, 0, legLength / 2)
			-- Alternate legs move out of step, like a real crawl.
			joint:SetAttribute("Phase", (index % 2 == 0) and math.pi or 0)
			joint.Parent = root
		end
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.HipHeight = 0.6
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	-- Keep it on its feet: no tripping, ragdolling or climbing.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid.Parent = model

	return model
end

local builders = {
	Crawler = buildCrawler,
}

-- Returns a fresh model for this monster type: your custom one if it exists, otherwise the code-built one.
function MonsterModels.Create(monsterType)
	local folder = ServerStorage:FindFirstChild("Monsters")
	local custom = folder and folder:FindFirstChild(monsterType)
	if custom then
		if custom:IsA("Model") and custom:FindFirstChildOfClass("Humanoid") and custom:FindFirstChild("HumanoidRootPart") then
			local clone = custom:Clone()
			clone.PrimaryPart = clone:FindFirstChild("HumanoidRootPart")
			return clone
		end
		warn(("[Monsters] ServerStorage > Monsters > %s needs a Humanoid and a HumanoidRootPart. Using the built-in model."):format(monsterType))
	end

	local builder = builders[monsterType]
	assert(builder, "[Monsters] No model for monster type: " .. tostring(monsterType))
	return builder()
end

return MonsterModels
