local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

local autoShootPhoto = false
local nearDistance = 45
local policeAlertDistance = 35
local clickCooldown = 0.85
local isBusy = false
local menuKey = Enum.KeyCode.RightShift

local safeCFrame = nil
local dingedNpcs = {}
local refreshToggleUi

local function clearMotion(root, humanoid)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		task.wait(0.02)
		humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
end

local function getCharacterRootPart(model)
	if not model then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("LowerTorso")
		or model:FindFirstChild("Head")
		or model:FindFirstChildWhichIsA("BasePart")
end

local function isRealPlayerCharacter(model)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character and model == plr.Character then
			return true
		end
	end
	return false
end

local function isPoliceOrSecurity(model)
	local nameLower = string.lower(model.Name)
	return string.find(nameLower, "police", 1, true) ~= nil
		or string.find(nameLower, "cop", 1, true) ~= nil
		or string.find(nameLower, "security", 1, true) ~= nil
		or string.find(nameLower, "guard", 1, true) ~= nil
		or string.find(nameLower, "شرط", 1, true) ~= nil
		or string.find(nameLower, "امن", 1, true) ~= nil
		or string.find(nameLower, "أمن", 1, true) ~= nil
end

local function scanArea(myRoot)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if player.Character then
		params.FilterDescendantsInstances = {player.Character}
	end

	local radius = math.max(nearDistance, policeAlertDistance)
	local parts = workspace:GetPartBoundsInRadius(myRoot.Position, radius, params)

	local checkedModels = {}
	local shoppers = {}
	local policeDetected = false

	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not checkedModels[model] and not isRealPlayerCharacter(model) then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				checkedModels[model] = true
				local targetPart = getCharacterRootPart(model)
				if targetPart then
					local distance = (targetPart.Position - myRoot.Position).Magnitude
					if isPoliceOrSecurity(model) then
						if distance <= policeAlertDistance then
							policeDetected = true
						end
					elseif distance > 1 and distance <= nearDistance then
						table.insert(shoppers, {
							model = model,
							part = targetPart,
							distance = distance
						})
					end
				end
			end
		end
	end

	return policeDetected, shoppers
end

local function escapeToSafety(root, humanoid)
	autoShootPhoto = false
	if refreshToggleUi then
		refreshToggleUi()
	end
	if not root then
		return
	end

	local escapeCFrame = safeCFrame or (root.CFrame * CFrame.new(0, 2, -65))
	root.Anchored = true
	root.CFrame = escapeCFrame
	task.wait(0.1)
	root.Anchored = false
	clearMotion(root, humanoid)
end

local function selectNextShopper(shoppers)
	if #shoppers == 0 then
		return nil, nil
	end

	for npcModel in pairs(dingedNpcs) do
		if not npcModel or not npcModel.Parent then
			dingedNpcs[npcModel] = nil
		end
	end

	local remaining = {}
	for _, entry in ipairs(shoppers) do
		if not dingedNpcs[entry.model] then
			table.insert(remaining, entry)
		end
	end

	if #remaining == 0 then
		table.clear(dingedNpcs)
		remaining = shoppers
	end

	table.sort(remaining, function(a, b)
		return a.distance < b.distance
	end)

	local chosen = remaining[1]
	return chosen.model, chosen.part
end

local function performDingClick()
	local viewport = camera.ViewportSize
	local x = viewport.X * 0.5
	local y = viewport.Y * 0.5

	VirtualInputManager:SendMouseMoveEvent(x, y, game)
	task.wait(0.03)
	VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
	task.wait(0.05)
	VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
end

local function stepAutomation()
	if isBusy then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	local policeDetected, shoppers = scanArea(root)
	if policeDetected then
		escapeToSafety(root, humanoid)
		return
	end

	if not autoShootPhoto then
		return
	end

	local targetModel, targetPart = selectNextShopper(shoppers)
	if not targetModel or not targetPart then
		return
	end

	isBusy = true
	local returnCFrame = root.CFrame

	root.Anchored = true
	local standPosition = targetPart.Position + Vector3.new(0, 1.5, 2.5)
	root.CFrame = CFrame.lookAt(standPosition, targetPart.Position)
	task.wait(0.15)

	if autoShootPhoto then
		performDingClick()
		dingedNpcs[targetModel] = true
		task.wait(0.12)
	end

	root.CFrame = returnCFrame
	root.Anchored = false
	clearMotion(root, humanoid)

	task.wait(clickCooldown)
	isBusy = false
end

local function addCorner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local function addStroke(instance, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 1.2
	stroke.Transparency = transparency or 0.25
	stroke.Parent = instance
end

if playerGui:FindFirstChild("PHOTO_FE") then
	playerGui.PHOTO_FE:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PHOTO_FE"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(236, 128)
frame.Position = UDim2.new(0.5, -118, 0.5, -64)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.Active = true
frame.Draggable = true
frame.Parent = screenGui
addCorner(frame, 10)
addStroke(frame, 0.2)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -16, 0, 24)
titleLabel.Position = UDim2.fromOffset(8, 6)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "PHOTO FE"
titleLabel.TextColor3 = Color3.new(1, 1, 1)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextSize = 14
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = frame

local toggleButton = Instance.new("TextButton")
toggleButton.Size = UDim2.fromOffset(220, 36)
toggleButton.Position = UDim2.fromOffset(8, 34)
toggleButton.Text = "auto shoot photo: OFF"
toggleButton.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
toggleButton.TextColor3 = Color3.new(1, 1, 1)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 12
toggleButton.BorderSizePixel = 0
toggleButton.Parent = frame
addCorner(toggleButton, 8)

local distanceLabel = Instance.new("TextLabel")
distanceLabel.Size = UDim2.fromOffset(140, 28)
distanceLabel.Position = UDim2.fromOffset(8, 76)
distanceLabel.BackgroundTransparency = 1
distanceLabel.Text = "المسافة: 45"
distanceLabel.TextColor3 = Color3.new(1, 1, 1)
distanceLabel.Font = Enum.Font.GothamBold
distanceLabel.TextSize = 12
distanceLabel.TextXAlignment = Enum.TextXAlignment.Left
distanceLabel.Parent = frame

local minusButton = Instance.new("TextButton")
minusButton.Size = UDim2.fromOffset(32, 26)
minusButton.Position = UDim2.fromOffset(154, 77)
minusButton.Text = "-"
minusButton.BackgroundColor3 = Color3.new(1, 1, 1)
minusButton.TextColor3 = Color3.new(0, 0, 0)
minusButton.Font = Enum.Font.GothamBold
minusButton.TextSize = 14
minusButton.BorderSizePixel = 0
minusButton.Parent = frame
addCorner(minusButton, 6)

local plusButton = Instance.new("TextButton")
plusButton.Size = UDim2.fromOffset(32, 26)
plusButton.Position = UDim2.fromOffset(192, 77)
plusButton.Text = "+"
plusButton.BackgroundColor3 = Color3.new(1, 1, 1)
plusButton.TextColor3 = Color3.new(0, 0, 0)
plusButton.Font = Enum.Font.GothamBold
plusButton.TextSize = 14
plusButton.BorderSizePixel = 0
plusButton.Parent = frame
addCorner(plusButton, 6)

local hintLabel = Instance.new("TextLabel")
hintLabel.Size = UDim2.new(1, -16, 0, 16)
hintLabel.Position = UDim2.fromOffset(8, 106)
hintLabel.BackgroundTransparency = 1
hintLabel.Text = "إخفاء/إظهار: RightShift"
hintLabel.TextColor3 = Color3.fromRGB(170, 170, 170)
hintLabel.Font = Enum.Font.Gotham
hintLabel.TextSize = 10
hintLabel.TextXAlignment = Enum.TextXAlignment.Left
hintLabel.Parent = frame

refreshToggleUi = function()
	toggleButton.Text = autoShootPhoto and "auto shoot photo: ON" or "auto shoot photo: OFF"
	toggleButton.BackgroundColor3 = autoShootPhoto and Color3.new(1, 1, 1) or Color3.fromRGB(30, 30, 30)
	toggleButton.TextColor3 = autoShootPhoto and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end

toggleButton.MouseButton1Click:Connect(function()
	autoShootPhoto = not autoShootPhoto
	if autoShootPhoto and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
		safeCFrame = player.Character.HumanoidRootPart.CFrame
	end
	refreshToggleUi()
end)

minusButton.MouseButton1Click:Connect(function()
	nearDistance = math.max(10, nearDistance - 5)
	distanceLabel.Text = "المسافة: " .. nearDistance
end)

plusButton.MouseButton1Click:Connect(function()
	nearDistance = math.min(120, nearDistance + 5)
	distanceLabel.Text = "المسافة: " .. nearDistance
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == menuKey and screenGui.Parent then
		frame.Visible = not frame.Visible
	end
end)

task.spawn(function()
	while screenGui.Parent do
		stepAutomation()
		task.wait(0.35)
	end
end)
