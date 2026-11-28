-- HudController (ModuleScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Controllers > HudController
--
-- Builds the on-screen HUD in code:
--   - phase timer at the top, e.g. "DAY 1 · 0:24" or "NIGHT 1 · 2:10"
--   - big banners like "THE LIGHT IS FADING..." (text lives in CycleConfig.Banners)
-- Placeholder styling for now. Restyle it later to match the game's look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CycleConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("CycleConfig"))

local HudController = {}

local PHASE_COLORS = {
	Day = Color3.fromRGB(235, 230, 220),
	Dusk = Color3.fromRGB(240, 170, 110),
	Night = Color3.fromRGB(150, 180, 255),
	Dawn = Color3.fromRGB(255, 210, 160),
}

local timerLabel = nil
local bannerLabel = nil
local bannerVersion = 0

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	timerLabel = Instance.new("TextLabel")
	timerLabel.Name = "PhaseTimer"
	timerLabel.AnchorPoint = Vector2.new(0.5, 0)
	timerLabel.Position = UDim2.new(0.5, 0, 0, 8)
	timerLabel.Size = UDim2.fromOffset(220, 36)
	timerLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	timerLabel.BackgroundTransparency = 0.35
	timerLabel.Font = Enum.Font.GothamBold
	timerLabel.TextSize = 20
	timerLabel.TextColor3 = PHASE_COLORS.Day
	timerLabel.Text = ""
	timerLabel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = timerLabel

	bannerLabel = Instance.new("TextLabel")
	bannerLabel.Name = "Banner"
	bannerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	bannerLabel.Position = UDim2.fromScale(0.5, 0.3)
	bannerLabel.Size = UDim2.new(0.8, 0, 0, 60)
	bannerLabel.BackgroundTransparency = 1
	bannerLabel.Font = Enum.Font.GothamBlack
	bannerLabel.TextScaled = true
	bannerLabel.TextColor3 = Color3.fromRGB(255, 235, 210)
	bannerLabel.TextTransparency = 1
	bannerLabel.TextStrokeTransparency = 1
	bannerLabel.Text = ""
	bannerLabel.Parent = gui
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = 48
	sizeLimit.Parent = bannerLabel

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function formatTime(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

local function updateTimer()
	local phase = workspace:GetAttribute("CyclePhase")
	if not phase then
		timerLabel.Text = ""
		return
	end
	local day = workspace:GetAttribute("CycleDay") or 1
	local endsAt = workspace:GetAttribute("CycleEndsAt") or 0
	local label = (phase == "Night") and ("NIGHT " .. day) or (phase == "Day") and ("DAY " .. day) or string.upper(phase)
	timerLabel.Text = ("%s · %s"):format(label, formatTime(endsAt - workspace:GetServerTimeNow()))
	timerLabel.TextColor3 = PHASE_COLORS[phase] or PHASE_COLORS.Day
end

local function showBanner(text)
	bannerVersion += 1
	local myVersion = bannerVersion
	bannerLabel.Text = text

	local fadeIn = TweenInfo.new(0.6)
	TweenService:Create(bannerLabel, fadeIn, { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()

	task.delay(3, function()
		-- Skip if a newer banner already replaced this one.
		if myVersion ~= bannerVersion then
			return
		end
		TweenService:Create(bannerLabel, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end

function HudController:Start()
	buildGui()

	workspace:GetAttributeChangedSignal("CyclePhase"):Connect(function()
		updateTimer()
		local banner = CycleConfig.Banners[workspace:GetAttribute("CyclePhase")]
		if banner then
			showBanner(banner)
		end
	end)

	-- Refresh the countdown a few times a second (no need for every frame).
	while true do
		updateTimer()
		task.wait(0.25)
	end
end

return HudController
