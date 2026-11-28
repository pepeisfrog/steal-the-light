-- SprintController (ModuleScript)
-- Studio location: StarterPlayer > StarterPlayerScripts > Client > Controllers > SprintController
--
-- Sprint input and the stamina bar.
--   PC: hold Left Shift.  Controller: click the left stick.  Mobile: on-screen Sprint button.
-- The client only tells the server "held" / "released". The server decides speed and stamina.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local SprintController = {}

local ACTION = "Sprint"

local sprintRemote = nil
local held = false

local function setHeld(value)
	if held ~= value then
		held = value
		sprintRemote:FireServer(value)
	end
end

local function onAction(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		setHeld(true)
	elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
		setHeld(false)
	end
	return Enum.ContextActionResult.Pass
end

local function buildBar()
	local player = Players.LocalPlayer

	local gui = Instance.new("ScreenGui")
	gui.Name = "StaminaHud"
	gui.ResetOnSpawn = false

	local back = Instance.new("Frame")
	back.Name = "StaminaBar"
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -62)
	back.Size = UDim2.fromOffset(200, 8)
	back.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	back.BackgroundTransparency = 0.3
	back.BorderSizePixel = 0
	back.Parent = gui
	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(1, 0)
	backCorner.Parent = back

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(150, 200, 255)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	gui.Parent = player:WaitForChild("PlayerGui")

	local visible = nil
	local function refresh()
		local stamina = player:GetAttribute("Stamina") or 100
		local maxStamina = player:GetAttribute("StaminaMax") or 100
		local fraction = math.clamp(stamina / maxStamina, 0, 1)
		fill.Size = UDim2.fromScale(fraction, 1)
		-- Turns orange when it's too low to start a new sprint.
		fill.BackgroundColor3 = fraction < 0.2 and Color3.fromRGB(255, 150, 80) or Color3.fromRGB(150, 200, 255)

		-- Hide the bar when stamina is full; show it while it's being used.
		local shouldShow = fraction < 1
		if shouldShow ~= visible then
			visible = shouldShow
			local transparency = shouldShow and 0 or 1
			TweenService:Create(back, TweenInfo.new(0.3), { BackgroundTransparency = shouldShow and 0.3 or 1 }):Play()
			TweenService:Create(fill, TweenInfo.new(0.3), { BackgroundTransparency = transparency }):Play()
		end
	end

	player:GetAttributeChangedSignal("Stamina"):Connect(refresh)
	refresh()
end

function SprintController:Start()
	sprintRemote = Remotes.Event("SprintInput")

	ContextActionService:BindAction(ACTION, onAction, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
	ContextActionService:SetTitle(ACTION, "Sprint")
	ContextActionService:SetPosition(ACTION, UDim2.new(1, -170, 1, -100))

	-- Stop sprinting if the game window loses focus while Shift is held, or on respawn.
	UserInputService.WindowFocusReleased:Connect(function()
		setHeld(false)
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		setHeld(false)
	end)

	buildBar()
end

return SprintController
