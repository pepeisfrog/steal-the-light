-- FireController (ModuleScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Controllers > FireController
--
-- What the player sees for fires and fuel:
--   - a label and fuel bar floating above every fire (owner, fire % and chest fuel)
--   - "LOGS 2/5" at the bottom of the screen while carrying logs
--   - in Studio with Debug on: a faint yellow ring showing the exact safe zone
-- Visual only. All the numbers come from the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local GameConfig = require(Config:WaitForChild("GameConfig"))
local FireConfig = require(Config:WaitForChild("FireConfig"))

local FireController = {}

local SHOW_RING = GameConfig.Debug and RunService:IsStudio()
local UPDATE_SECONDS = 0.2

local tracked = {} -- [FirePit] = { fill, label, ring }

local function buildBar(pit)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FuelBar"
	billboard.Size = UDim2.fromOffset(150, 54)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.MaxDistance = 100
	billboard.LightInfluence = 0
	billboard.Adornee = pit
	billboard.Parent = pit

	local owner = Instance.new("TextLabel")
	owner.Name = "Owner"
	owner.Size = UDim2.new(1, 0, 0, 18)
	owner.BackgroundTransparency = 1
	owner.Font = Enum.Font.GothamBlack
	owner.TextSize = 15
	owner.TextStrokeTransparency = 0.5
	owner.Parent = billboard

	local label = Instance.new("TextLabel")
	label.Position = UDim2.new(0, 0, 0, 18)
	label.Size = UDim2.new(1, 0, 0, 16)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.fromRGB(255, 230, 200)
	label.TextStrokeTransparency = 0.5
	label.Parent = billboard

	local back = Instance.new("Frame")
	back.Position = UDim2.new(0, 0, 0, 38)
	back.Size = UDim2.new(1, 0, 0, 10)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	back.BorderSizePixel = 0
	back.Parent = billboard

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 140, 50)
	fill.BorderSizePixel = 0
	fill.Parent = back

	return fill, label, billboard, owner
end

local function buildRing()
	local ring = Instance.new("Part")
	ring.Name = "SafeZoneRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 220, 80)
	ring.Transparency = 0.85
	ring.Parent = workspace
	return ring
end

local function track(pit)
	if tracked[pit] or not pit:IsA("BasePart") then
		return
	end
	local fill, label, billboard, owner = buildBar(pit)
	tracked[pit] = {
		fill = fill,
		label = label,
		owner = owner,
		billboard = billboard,
		ring = SHOW_RING and buildRing() or nil,
	}
end

local function untrack(pit)
	local entry = tracked[pit]
	if entry then
		if entry.ring then
			entry.ring:Destroy()
		end
		entry.billboard:Destroy()
		tracked[pit] = nil
	end
end

local function updateAll()
	for pit, entry in tracked do
		if not pit:IsDescendantOf(workspace) then
			untrack(pit)
			continue
		end

		local fuel = pit:GetAttribute("Fuel") or 0
		local maxFuel = pit:GetAttribute("MaxFuel") or FireConfig.MaxFuel
		local radius = pit:GetAttribute("Radius") or 0
		local chest = pit.Parent and pit.Parent:FindFirstChild("FuelChest")
		local chestFuel = math.floor(chest and chest:GetAttribute("Fuel") or 0)

		-- Whose base is this?
		local base = pit.Parent
		local ownerId = base and base:GetAttribute("OwnerUserId")
		if ownerId == Players.LocalPlayer.UserId then
			entry.owner.Text = "YOUR BASE"
			entry.owner.TextColor3 = Color3.fromRGB(140, 255, 160)
		elseif ownerId then
			entry.owner.Text = ("%s's Base"):format(base:GetAttribute("OwnerName") or "?")
			entry.owner.TextColor3 = Color3.fromRGB(255, 230, 200)
		else
			entry.owner.Text = "EMPTY"
			entry.owner.TextColor3 = Color3.fromRGB(150, 150, 160)
		end

		entry.fill.Size = UDim2.fromScale(math.clamp(fuel / maxFuel, 0, 1), 1)
		if fuel > 0 then
			entry.label.Text = ("FIRE %d%%  ·  CHEST %d"):format(math.floor(fuel / maxFuel * 100 + 0.5), chestFuel)
			entry.label.TextColor3 = Color3.fromRGB(255, 230, 200)
		else
			entry.label.Text = ("FIRE OUT  ·  CHEST %d"):format(chestFuel)
			entry.label.TextColor3 = Color3.fromRGB(255, 90, 90)
		end

		if entry.ring then
			if radius > 0 then
				local groundY = pit.Position.Y - pit.Size.Y / 2 + 0.05
				entry.ring.Size = Vector3.new(0.1, radius * 2, radius * 2)
				entry.ring.CFrame = CFrame.new(pit.Position.X, groundY, pit.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
				entry.ring.Transparency = 0.85
			else
				entry.ring.Transparency = 1
			end
		end
	end
end

local function buildCarryLabel()
	local gui = Instance.new("ScreenGui")
	gui.Name = "FuelHud"
	gui.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -90)
	label.Size = UDim2.fromOffset(140, 32)
	label.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	label.BackgroundTransparency = 0.35
	label.Font = Enum.Font.GothamBold
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(235, 200, 150)
	label.Visible = false
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	local player = Players.LocalPlayer
	gui.Parent = player:WaitForChild("PlayerGui")

	local function refresh()
		local carried = player:GetAttribute("CarriedLogs") or 0
		label.Visible = carried > 0
		label.Text = ("LOGS %d/%d"):format(carried, FireConfig.CarryLimit)
	end
	player:GetAttributeChangedSignal("CarriedLogs"):Connect(refresh)
	refresh()
end

-- Tell the player if the server had no free base for them.
local function watchNoBase()
	local player = Players.LocalPlayer
	local function check()
		if player:GetAttribute("BaseName") == "" then
			for _ = 1, 10 do
				local ok = pcall(function()
					game:GetService("StarterGui"):SetCore("SendNotification", {
						Title = "No free base",
						Text = "This server is full of bases. You can still explore.",
						Duration = 8,
					})
				end)
				if ok then
					return
				end
				task.wait(1)
			end
		end
	end
	player:GetAttributeChangedSignal("BaseName"):Connect(check)
	check()
end

function FireController:Start()
	buildCarryLabel()
	task.spawn(watchNoBase)

	-- Bases can stream in and out as players move around, so watch for fire pits appearing.
	local bases = workspace:WaitForChild("Bases")
	for _, item in bases:GetDescendants() do
		if item.Name == "FirePit" then
			track(item)
		end
	end
	bases.DescendantAdded:Connect(function(item)
		if item.Name == "FirePit" then
			track(item)
		end
	end)

	while true do
		updateAll()
		task.wait(UPDATE_SECONDS)
	end
end

return FireController
