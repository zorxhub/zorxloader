--============================================================
-- ZORX HUB - FULL FIX
--============================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Parent GUI (gethui kalau ada, fallback PlayerGui)
local guiParent = playerGui
pcall(function()
	if gethui then guiParent = gethui() end
end)

-- Hapus instance lama biar tidak dobel kalau script dijalankan ulang
pcall(function()
	for _, root in ipairs({ guiParent, playerGui }) do
		local old = root:FindFirstChild("ZorXHub")
		if old then old:Destroy() end
		local oldN = root:FindFirstChild("ZorxTopNotifContainer")
		if oldN then oldN:Destroy() end
	end
end)

local reqFunc = (type(request) == "function" and request)
	or (syn and type(syn.request) == "function" and syn.request)
	or (http and type(http.request) == "function" and http.request)
	or (type(http_request) == "function" and http_request)
	or nil

local DB = "https://zorx-broadcast-default-rtdb.firebaseio.com"

-- ============================================================
-- HELPER AVATAR (pakai GetUserThumbnailAsync, bukan URL web)
-- ============================================================
local avatarCache = {}
local function fetchAvatar(userId)
	userId = tonumber(userId) or 1
	if avatarCache[userId] then return avatarCache[userId] end
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and img then
		avatarCache[userId] = img
		return img
	end
	return ""
end

local function setAvatar(imageLabel, userId)
	task.spawn(function()
		local img = fetchAvatar(userId)
		if imageLabel and imageLabel.Parent then
			imageLabel.Image = img
		end
	end)
end

-- ============================================================
-- LICENSE GATE
-- ============================================================
local isLicensed, expireTime, userRole = true, 9999999999999, "Owner"

local Colors = {
	Background   = Color3.fromRGB(15, 15, 18),
	Sidebar      = Color3.fromRGB(18, 18, 22),
	Panel        = Color3.fromRGB(22, 22, 27),
	Slot         = Color3.fromRGB(28, 28, 34),
	SlotHover    = Color3.fromRGB(38, 38, 46),
	Text         = Color3.fromRGB(240, 240, 240),
	SubText      = Color3.fromRGB(140, 140, 150),
	Stroke       = Color3.fromRGB(45, 45, 55),
	PillBg       = Color3.fromRGB(28, 28, 34),
	PillStroke   = Color3.fromRGB(45, 45, 55),
	PillText     = Color3.fromRGB(240, 240, 240),
	Red          = Color3.fromRGB(220, 50, 60)
}

local DefaultPillBg = Color3.fromRGB(28, 28, 34)
local DefaultPillStroke = Color3.fromRGB(45, 45, 55)
local DefaultPillText = Color3.fromRGB(240, 240, 240)
local DefaultBorder = Color3.fromRGB(45, 45, 55)
local InfoLogoBorder = Color3.fromRGB(160, 80, 255)
local NoneDotColor = Color3.fromRGB(45, 45, 55)

local function getGameName()
	local name = "Unknown Game"
	pcall(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		if ok and info and info.Name then
			name = info.Name
		else
			name = game.Name
		end
	end)
	if not name or name == "" then name = "Unknown Game" end
	return name
end

local function getExecutorName()
	if identifyexecutor then
		local success, name = pcall(identifyexecutor)
		if success and name then return name end
	elseif getexecutorname then
		local success, name = pcall(getexecutorname)
		if success and name then return name end
	end
	if syn then return "Synapse X"
	elseif fluxus then return "Fluxus"
	elseif hydrogen then return "Hydrogen"
	elseif delta then return "Delta"
	elseif codex then return "Codex"
	elseif arceus then return "Arceus X"
	elseif solara then return "Solara"
	elseif wave then return "Wave"
	else return "Unknown Executor" end
end

local detectedExecutor = getExecutorName()

local ThemeColors = {
	None   = { bg = DefaultPillBg,       stroke = DefaultPillStroke,           text = DefaultPillText,           border = DefaultBorder,  infoLogo = InfoLogoBorder },
	Biru   = { bg = Color3.fromRGB(25,55,130),   stroke = Color3.fromRGB(60,120,220),  text = Color3.fromRGB(220,235,255), border = Color3.fromRGB(60,120,220),  infoLogo = Color3.fromRGB(60,120,220) },
	Ungu   = { bg = Color3.fromRGB(80,35,130),   stroke = Color3.fromRGB(160,90,220),  text = Color3.fromRGB(235,220,255), border = Color3.fromRGB(160,90,220),  infoLogo = Color3.fromRGB(160,90,220) },
	Hijau  = { bg = Color3.fromRGB(25,100,50),   stroke = Color3.fromRGB(60,180,90),   text = Color3.fromRGB(220,255,225), border = Color3.fromRGB(60,180,90),   infoLogo = Color3.fromRGB(60,180,90) },
	Kuning = { bg = Color3.fromRGB(140,120,25),  stroke = Color3.fromRGB(220,200,60),  text = Color3.fromRGB(255,250,215), border = Color3.fromRGB(220,200,60),  infoLogo = Color3.fromRGB(220,200,60) },
	Oren   = { bg = Color3.fromRGB(150,75,20),   stroke = Color3.fromRGB(230,140,50),  text = Color3.fromRGB(255,235,215), border = Color3.fromRGB(230,140,50),  infoLogo = Color3.fromRGB(230,140,50) },
	Merah  = { bg = Color3.fromRGB(130,25,30),   stroke = Color3.fromRGB(220,60,70),   text = Color3.fromRGB(255,220,220), border = Color3.fromRGB(220,60,70),   infoLogo = Color3.fromRGB(220,60,70) },
	Pink   = { bg = Color3.fromRGB(140,40,90),   stroke = Color3.fromRGB(230,100,160), text = Color3.fromRGB(255,225,240), border = Color3.fromRGB(230,100,160), infoLogo = Color3.fromRGB(230,100,160) },
	Cyan   = { bg = Color3.fromRGB(20,100,110),  stroke = Color3.fromRGB(60,200,210),  text = Color3.fromRGB(215,250,255), border = Color3.fromRGB(60,200,210),  infoLogo = Color3.fromRGB(60,200,210) },
	Putih  = { bg = Color3.fromRGB(180,180,185), stroke = Color3.fromRGB(240,240,245), text = Color3.fromRGB(30,30,35),    border = Color3.fromRGB(240,240,245), infoLogo = Color3.fromRGB(240,240,245) },
	Hitam  = { bg = Color3.fromRGB(15,15,18),    stroke = Color3.fromRGB(50,50,55),    text = Color3.fromRGB(240,240,240), border = Color3.fromRGB(50,50,55),    infoLogo = Color3.fromRGB(50,50,55) },
	Emas   = { bg = Color3.fromRGB(140,100,20),  stroke = Color3.fromRGB(230,190,60),  text = Color3.fromRGB(255,245,210), border = Color3.fromRGB(230,190,60),  infoLogo = Color3.fromRGB(230,190,60) },
	Abu    = { bg = Color3.fromRGB(60,60,70),    stroke = Color3.fromRGB(120,120,135), text = Color3.fromRGB(240,240,240), border = Color3.fromRGB(120,120,135), infoLogo = Color3.fromRGB(120,120,135) },
	Lime   = { bg = Color3.fromRGB(80,140,25),   stroke = Color3.fromRGB(160,230,60),  text = Color3.fromRGB(240,255,215), border = Color3.fromRGB(160,230,60),  infoLogo = Color3.fromRGB(160,230,60) },
	Marun  = { bg = Color3.fromRGB(80,20,30),    stroke = Color3.fromRGB(150,50,60),   text = Color3.fromRGB(255,220,220), border = Color3.fromRGB(150,50,60),   infoLogo = Color3.fromRGB(150,50,60) },
	Navy   = { bg = Color3.fromRGB(15,25,70),    stroke = Color3.fromRGB(45,70,150),   text = Color3.fromRGB(215,225,255), border = Color3.fromRGB(45,70,150),   infoLogo = Color3.fromRGB(45,70,150) },
	Rainbow = { bg = DefaultPillBg, stroke = DefaultPillStroke, text = DefaultPillText, border = DefaultBorder, infoLogo = InfoLogoBorder },
}

local ActiveTheme = "None"
local RainbowActive = false
local RainbowHue = 0

local function getTodayDate()
	return os.date("%d/%m/%Y")
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ZorXHub"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 10
ScreenGui.Parent = guiParent

-- ============================================================
-- FIX: ForceDestroyAll sekarang didefinisikan
-- ============================================================
local licenseConnection
local fpsConnection
local rainbowConnection
local alive = true

function ForceDestroyAll()
	alive = false
	pcall(function() if licenseConnection then licenseConnection:Disconnect() end end)
	pcall(function() if fpsConnection then fpsConnection:Disconnect() end end)
	pcall(function() if rainbowConnection then rainbowConnection:Disconnect() end end)
	pcall(function() ScreenGui:Destroy() end)
	for _, root in ipairs({ guiParent, playerGui }) do
		pcall(function()
			local c = root:FindFirstChild("ZorxTopNotifContainer")
			if c then c:Destroy() end
		end)
	end
end

local PopupLayer = Instance.new("Frame")
PopupLayer.Name = "PopupLayer"
PopupLayer.Size = UDim2.new(1, 0, 1, 0)
PopupLayer.BackgroundTransparency = 1
PopupLayer.ZIndex = 50
PopupLayer.Parent = ScreenGui

local unreadAnnouncements = 0
local UnreadDot

local PanelRegistry = {
	ChatPanel = nil,
	ChatCloseFn = nil,
	AnnouncementPanel = nil,
}

local function createTopRightNotification(titleText, messageText, iconId, duration)
	duration = duration or 6
	local container = guiParent:FindFirstChild("ZorxTopNotifContainer")
	if not container then
		container = Instance.new("ScreenGui")
		container.Name = "ZorxTopNotifContainer"
		container.ResetOnSpawn = false
		container.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		container.IgnoreGuiInset = true
		container.DisplayOrder = 999
		container.Parent = guiParent
	end

	local notif = Instance.new("Frame")
	notif.Name = "TopNotif"
	notif.Size = UDim2.new(0, 360, 0, 68)
	notif.Position = UDim2.new(1, -20, 0, -100)
	notif.AnchorPoint = Vector2.new(1, 0)
	notif.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	notif.BorderSizePixel = 0
	notif.ClipsDescendants = true
	notif.ZIndex = 1000
	notif.Parent = container

	local nCorner = Instance.new("UICorner")
	nCorner.CornerRadius = UDim.new(0, 8)
	nCorner.Parent = notif

	local nStroke = Instance.new("UIStroke")
	nStroke.Color = Color3.fromRGB(45, 45, 55)
	nStroke.Thickness = 1.5
	nStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	nStroke.Parent = notif

	local nIcon = Instance.new("ImageLabel")
	nIcon.Size = UDim2.new(0, 36, 0, 36)
	nIcon.Position = UDim2.new(0, 8, 0, 8)
	nIcon.BackgroundTransparency = 1
	nIcon.Image = "rbxassetid://" .. tostring(iconId or "134572030759999")
	nIcon.ScaleType = Enum.ScaleType.Fit
	nIcon.ZIndex = 1002
	nIcon.Parent = notif

	local nTitle = Instance.new("TextLabel")
	nTitle.Size = UDim2.new(1, -75, 0, 14)
	nTitle.Position = UDim2.new(0, 52, 0, 8)
	nTitle.BackgroundTransparency = 1
	nTitle.Text = titleText or "System Announcement"
	nTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	nTitle.Font = Enum.Font.GothamBold
	nTitle.TextSize = 12
	nTitle.TextXAlignment = Enum.TextXAlignment.Left
	nTitle.ZIndex = 1001
	nTitle.Parent = notif

	local nDesc = Instance.new("TextLabel")
	nDesc.Size = UDim2.new(1, -65, 0, 14)
	nDesc.Position = UDim2.new(0, 52, 0, 26)
	nDesc.BackgroundTransparency = 1
	nDesc.Text = messageText or "Pesan..."
	nDesc.TextColor3 = Color3.fromRGB(200, 200, 210)
	nDesc.Font = Enum.Font.GothamMedium
	nDesc.TextSize = 10
	nDesc.TextXAlignment = Enum.TextXAlignment.Left
	nDesc.TextYAlignment = Enum.TextYAlignment.Center
	nDesc.TextWrapped = false
	nDesc.TextTruncate = Enum.TextTruncate.AtEnd
	nDesc.ZIndex = 1001
	nDesc.Parent = notif

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 18, 0, 18)
	closeBtn.Position = UDim2.new(1, -22, 0, 5)
	closeBtn.BackgroundTransparency = 1
	closeBtn.Text = ""
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 1002
	closeBtn.Parent = notif

	local closeIcon = Instance.new("ImageLabel")
	closeIcon.Size = UDim2.new(0, 9, 0, 9)
	closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
	closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	closeIcon.BackgroundTransparency = 1
	closeIcon.Image = "rbxassetid://85435035697164"
	closeIcon.ImageColor3 = Color3.fromRGB(170, 170, 180)
	closeIcon.ScaleType = Enum.ScaleType.Fit
	closeIcon.ZIndex = 1003
	closeIcon.Parent = closeBtn

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -16, 0, 3)
	barBg.Position = UDim2.new(0, 8, 1, -8)
	barBg.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 1001
	barBg.Parent = notif

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 1002
	barFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = barFill

	TweenService:Create(notif, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -20, 0, 20)
	}):Play()

	TweenService:Create(barFill, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 0, 1, 0)
	}):Play()

	local dismissed = false
	local function dismiss()
		if dismissed then return end
		dismissed = true
		local slideUp = TweenService:Create(notif, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			Position = UDim2.new(1, -20, 0, -100)
		})
		slideUp:Play()
		slideUp.Completed:Connect(function()
			notif:Destroy()
		end)
	end

	closeBtn.MouseButton1Click:Connect(dismiss)
	task.delay(duration, function() if notif and notif.Parent then dismiss() end end)
end

local function sendNotification(titleText, messageText, iconId, duration)
	duration = duration or 6

	local notif = Instance.new("Frame")
	notif.Name = "ZorxNotif"
	notif.Size = UDim2.new(0, 0, 0, 0)
	notif.Position = UDim2.new(0.5, 0, 0, 110)
	notif.AnchorPoint = Vector2.new(0.5, 0.5)
	notif.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	notif.BorderSizePixel = 0
	notif.ZIndex = 1000
	notif.ClipsDescendants = true
	notif.Parent = ScreenGui

	local nCorner = Instance.new("UICorner")
	nCorner.CornerRadius = UDim.new(0, 8)
	nCorner.Parent = notif

	local nStroke = Instance.new("UIStroke")
	nStroke.Color = Color3.fromRGB(45, 45, 55)
	nStroke.Thickness = 1.2
	nStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	nStroke.Parent = notif

	local iconBox = Instance.new("Frame")
	iconBox.Size = UDim2.new(0, 36, 0, 36)
	iconBox.Position = UDim2.new(0, 8, 0, 8)
	iconBox.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	iconBox.BorderSizePixel = 0
	iconBox.ZIndex = 1001
	iconBox.Parent = notif

	local ibCorner = Instance.new("UICorner")
	ibCorner.CornerRadius = UDim.new(0, 6)
	ibCorner.Parent = iconBox

	local ibStroke = Instance.new("UIStroke")
	ibStroke.Color = Color3.fromRGB(45, 45, 55)
	ibStroke.Thickness = 1
	ibStroke.Parent = iconBox

	local nIcon = Instance.new("ImageLabel")
	nIcon.Size = UDim2.new(1, 0, 1, 0)
	nIcon.Position = UDim2.new(0, 0, 0, 0)
	nIcon.BackgroundTransparency = 1
	nIcon.Image = "rbxassetid://" .. tostring(iconId or "134572030759999")
	nIcon.ScaleType = Enum.ScaleType.Fit
	nIcon.ZIndex = 1002
	nIcon.Parent = iconBox

	local imgCorner = Instance.new("UICorner")
	imgCorner.CornerRadius = UDim.new(0, 6)
	imgCorner.Parent = nIcon

	local nTitle = Instance.new("TextLabel")
	nTitle.Size = UDim2.new(1, -75, 0, 14)
	nTitle.Position = UDim2.new(0, 52, 0, 6)
	nTitle.BackgroundTransparency = 1
	nTitle.Text = titleText or "ZorX Announcements"
	nTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	nTitle.Font = Enum.Font.GothamBold
	nTitle.TextSize = 11
	nTitle.TextXAlignment = Enum.TextXAlignment.Left
	nTitle.ZIndex = 1001
	nTitle.Parent = notif

	local subFrame = Instance.new("Frame")
	subFrame.Size = UDim2.new(1, -75, 0, 12)
	subFrame.Position = UDim2.new(0, 52, 0, 21)
	subFrame.BackgroundTransparency = 1
	subFrame.ZIndex = 1001
	subFrame.Parent = notif

	local subList = Instance.new("UIListLayout")
	subList.FillDirection = Enum.FillDirection.Horizontal
	subList.SortOrder = Enum.SortOrder.LayoutOrder
	subList.Padding = UDim.new(0, 4)
	subList.Parent = subFrame

	local fromLabel = Instance.new("TextLabel")
	fromLabel.Size = UDim2.new(0, 0, 1, 0)
	fromLabel.AutomaticSize = Enum.AutomaticSize.X
	fromLabel.BackgroundTransparency = 1
	fromLabel.Text = "From"
	fromLabel.TextColor3 = Color3.fromRGB(140, 140, 150)
	fromLabel.Font = Enum.Font.Gotham
	fromLabel.TextSize = 9.5
	fromLabel.TextXAlignment = Enum.TextXAlignment.Left
	fromLabel.LayoutOrder = 1
	fromLabel.ZIndex = 1001
	fromLabel.Parent = subFrame

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(0, 0, 1, 0)
	nameLabel.AutomaticSize = Enum.AutomaticSize.X
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "ZorX"
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = 9.5
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.LayoutOrder = 2
	nameLabel.ZIndex = 1001
	nameLabel.Parent = subFrame

	local ownerLabel = Instance.new("TextLabel")
	ownerLabel.Size = UDim2.new(0, 0, 1, 0)
	ownerLabel.AutomaticSize = Enum.AutomaticSize.X
	ownerLabel.BackgroundTransparency = 1
	ownerLabel.Text = "[OWNER]"
	ownerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	ownerLabel.Font = Enum.Font.GothamBold
	ownerLabel.TextSize = 9.5
	ownerLabel.TextXAlignment = Enum.TextXAlignment.Left
	ownerLabel.LayoutOrder = 3
	ownerLabel.ZIndex = 1001
	ownerLabel.Parent = subFrame

	task.spawn(function()
		local hue = 0
		while alive and ownerLabel and ownerLabel.Parent do
			hue = (hue + 0.01) % 1
			ownerLabel.TextColor3 = Color3.fromHSV(hue, 0.9, 1)
			task.wait(0.03)
		end
	end)

	local nDesc = Instance.new("TextLabel")
	nDesc.Size = UDim2.new(1, -60, 0, 24)
	nDesc.Position = UDim2.new(0, 52, 0, 35)
	nDesc.BackgroundTransparency = 1
	nDesc.Text = messageText or "Pesan broadcast..."
	nDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
	nDesc.Font = Enum.Font.GothamMedium
	nDesc.TextSize = 9.5
	nDesc.TextXAlignment = Enum.TextXAlignment.Left
	nDesc.TextYAlignment = Enum.TextYAlignment.Top
	nDesc.TextWrapped = true
	nDesc.ZIndex = 1001
	nDesc.Parent = notif

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 18, 0, 18)
	closeBtn.Position = UDim2.new(1, -22, 0, 5)
	closeBtn.BackgroundTransparency = 1
	closeBtn.Text = ""
	closeBtn.AutoButtonColor = false
	closeBtn.ZIndex = 1002
	closeBtn.Parent = notif

	local closeIcon = Instance.new("ImageLabel")
	closeIcon.Size = UDim2.new(0, 9, 0, 9)
	closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
	closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	closeIcon.BackgroundTransparency = 1
	closeIcon.Image = "rbxassetid://85435035697164"
	closeIcon.ImageColor3 = Color3.fromRGB(170, 170, 180)
	closeIcon.ScaleType = Enum.ScaleType.Fit
	closeIcon.ZIndex = 1003
	closeIcon.Parent = closeBtn

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -16, 0, 2.5)
	barBg.Position = UDim2.new(0, 8, 1, -5)
	barBg.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 1001
	barBg.Parent = notif

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 1002
	barFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = barFill

	TweenService:Create(notif, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 330, 0, 68)
	}):Play()

	TweenService:Create(barFill, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 0, 1, 0)
	}):Play()

	local dismissed = false
	local function dismiss()
		if dismissed then return end
		dismissed = true
		local scaleDown = TweenService:Create(notif, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
			Size = UDim2.new(0, 0, 0, 0)
		})
		scaleDown:Play()
		scaleDown.Completed:Connect(function()
			notif:Destroy()
		end)
	end

	closeBtn.MouseButton1Click:Connect(dismiss)

	task.delay(duration, function()
		if notif and notif.Parent then
			dismiss()
		end
	end)
end

task.spawn(function()
	local lastTimeChecked = 0
	while alive and task.wait(3) do
		if reqFunc then
			pcall(function()
				local response = reqFunc({
					Url = DB .. "/broadcast.json",
					Method = "GET"
				})
				if response and (response.StatusCode == 200 or response.Status == 200) then
					local data = HttpService:JSONDecode(response.Body)
					if data and data.Pesan and data.Waktu then
						if data.Waktu > lastTimeChecked then
							if lastTimeChecked ~= 0 then
								local fotoAsset = data.IconId or "134572030759999"
								sendNotification("ZorX Announcements", data.Pesan, fotoAsset, 7)

								if UnreadDot then
									UnreadDot.Visible = true
									unreadAnnouncements = unreadAnnouncements + 1
								end
								if _G.AddAnnouncement then
									_G.AddAnnouncement(data.Pesan)
								end
							end
							lastTimeChecked = data.Waktu
						end
					end
				end
			end)
		end
	end
end)

-- ============================================================
-- MAIN UI
-- ============================================================
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Size = UDim2.new(0, 480, 0, 300)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.BackgroundColor3 = Colors.Background
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = true
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = DefaultBorder
MainStroke.Thickness = 1.5
MainStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MainStroke.Parent = Main

local allBorders = {}
local function registerBorder(stroke)
	table.insert(allBorders, stroke)
end
registerBorder(MainStroke)

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Name = "MinimizeBtn"
MinimizeBtn.Size = UDim2.new(0, 45, 0, 45)
MinimizeBtn.Position = UDim2.new(0.5, -22, 0.5, -22)
MinimizeBtn.BackgroundColor3 = Colors.Background
MinimizeBtn.BorderSizePixel = 0
MinimizeBtn.Text = "Z"
MinimizeBtn.TextColor3 = Colors.Text
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 26
MinimizeBtn.AutoButtonColor = false
MinimizeBtn.Visible = false
MinimizeBtn.Active = true
MinimizeBtn.Draggable = true
MinimizeBtn.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(0, 10)
MiniCorner.Parent = MinimizeBtn

local MinimizeStroke = Instance.new("UIStroke")
MinimizeStroke.Color = DefaultBorder
MinimizeStroke.Thickness = 1
MinimizeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
MinimizeStroke.Parent = MinimizeBtn
registerBorder(MinimizeStroke)

local function setUIOpen(open)
	Main.Visible = open
	PopupLayer.Visible = open
	MinimizeBtn.Visible = not open
	if not open then
		if PanelRegistry.ChatCloseFn then PanelRegistry.ChatCloseFn() end
		if PanelRegistry.AnnouncementPanel then
			PanelRegistry.AnnouncementPanel.Visible = false
			PanelRegistry.AnnouncementPanel.Size = UDim2.new(0, 260, 0, 42)
		end
	end
end

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 32)
TopBar.BackgroundColor3 = Colors.Background
TopBar.BorderSizePixel = 0
TopBar.Parent = Main

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 10)
TopCorner.Parent = TopBar

local LogoImg = Instance.new("ImageLabel")
LogoImg.Size = UDim2.new(0, 18, 0, 18)
LogoImg.Position = UDim2.new(0, 14, 0.5, -9)
LogoImg.BackgroundTransparency = 1
LogoImg.Image = "rbxassetid://82414580295798"
LogoImg.ScaleType = Enum.ScaleType.Fit
LogoImg.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.Size = UDim2.new(0, 100, 1, 0)
Title.Position = UDim2.new(0, 38, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "ZORX"
Title.TextColor3 = Colors.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 11
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local PillContainer = Instance.new("Frame")
PillContainer.Name = "PillContainer"
PillContainer.Size = UDim2.new(0, 0, 0, 22)
PillContainer.AutomaticSize = Enum.AutomaticSize.X
PillContainer.Position = UDim2.new(1, -85, 0.5, -11)
PillContainer.AnchorPoint = Vector2.new(1, 0)
PillContainer.BackgroundTransparency = 1
PillContainer.Parent = TopBar

local PillList = Instance.new("UIListLayout")
PillList.FillDirection = Enum.FillDirection.Horizontal
PillList.HorizontalAlignment = Enum.HorizontalAlignment.Right
PillList.VerticalAlignment = Enum.VerticalAlignment.Center
PillList.Padding = UDim.new(0, 4)
PillList.SortOrder = Enum.SortOrder.LayoutOrder
PillList.Parent = PillContainer

local allPills = {}
local allPillStrokes = {}
local allPillTexts = {}
local infoLogoBorders = {}

local function registerInfoLogoBorder(stroke)
	table.insert(infoLogoBorders, stroke)
end

local function createAvatarPill(layoutOrder, visible)
	local pill = Instance.new("TextButton")
	pill.Size = UDim2.new(0, 22, 0, 22)
	pill.BackgroundColor3 = DefaultPillBg
	pill.BorderSizePixel = 0
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.LayoutOrder = layoutOrder or 0
	pill.Visible = (visible ~= false)
	pill.Parent = PillContainer

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(1, 0)
	pCorner.Parent = pill

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = DefaultPillStroke
	pStroke.Thickness = 1
	pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pStroke.Parent = pill

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.Size = UDim2.new(1, -2, 1, -2)
	avatar.Position = UDim2.new(0.5, 0, 0.5, 0)
	avatar.AnchorPoint = Vector2.new(0.5, 0.5)
	avatar.BackgroundTransparency = 1
	avatar.ScaleType = Enum.ScaleType.Crop
	avatar.Parent = pill
	setAvatar(avatar, player.UserId)

	local avCorner = Instance.new("UICorner")
	avCorner.CornerRadius = UDim.new(1, 0)
	avCorner.Parent = avatar

	pill.MouseButton1Click:Connect(function()
		local profileUrl = "https://www.roblox.com/users/" .. player.UserId .. "/profile"
		pcall(function()
			if setclipboard then setclipboard(profileUrl)
			elseif toclipboard then toclipboard(profileUrl) end
		end)
		createTopRightNotification("Profile Link", "Link profil berhasil di-copy!", "82414580295798", 4)
	end)

	table.insert(allPills, pill)
	table.insert(allPillStrokes, pStroke)

	return pill
end

local function createPill(textText, width, iconId, layoutOrder, visible)
	local pill = Instance.new("Frame")
	pill.Size = UDim2.new(0, width, 0, 22)
	pill.BackgroundColor3 = DefaultPillBg
	pill.BorderSizePixel = 0
	pill.LayoutOrder = layoutOrder or 0
	pill.Visible = (visible ~= false)
	pill.Parent = PillContainer

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 5)
	pCorner.Parent = pill

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = DefaultPillStroke
	pStroke.Thickness = 1
	pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pStroke.Parent = pill

	local hasIcon = (iconId and iconId ~= "")

	if hasIcon then
		local pIcon = Instance.new("ImageLabel")
		pIcon.Size = UDim2.new(0, 15, 0, 15)
		pIcon.Position = UDim2.new(0, 9, 0.5, -7.5)
		pIcon.BackgroundTransparency = 1
		pIcon.Image = "rbxassetid://" .. iconId
		pIcon.ScaleType = Enum.ScaleType.Fit
		pIcon.Parent = pill
	end

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, hasIcon and -24 or 0, 1, 0)
	txt.Position = UDim2.new(0, hasIcon and 22 or 0, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Text = textText
	txt.TextColor3 = DefaultPillText
	txt.Font = Enum.Font.GothamBold
	txt.TextSize = 10
	txt.TextXAlignment = Enum.TextXAlignment.Center
	txt.TextTruncate = Enum.TextTruncate.AtEnd
	txt.Parent = pill

	table.insert(allPills, pill)
	table.insert(allPillStrokes, pStroke)
	table.insert(allPillTexts, txt)

	return pill, txt
end

local avatarCard = createAvatarPill(0, false)

local nameLength = #player.Name
local namePillWidth = math.clamp(nameLength * 6 + 16, 40, 120)
local nickCard, nickText = createPill(player.Name, namePillWidth, "", 1, false)

local trialCard, trialText = createPill(userRole, 50, "", 2, false)

local zeroCard, zeroText

if userRole == "Owner" then
	local ownerLogoId = "101333861338829"

	zeroCard = Instance.new("Frame")
	zeroCard.Size = UDim2.new(0, 32, 0, 22)
	zeroCard.BackgroundColor3 = DefaultPillBg
	zeroCard.BorderSizePixel = 0
	zeroCard.LayoutOrder = 3
	zeroCard.Visible = false
	zeroCard.Parent = PillContainer

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 5)
	pCorner.Parent = zeroCard

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = DefaultPillStroke
	pStroke.Thickness = 1
	pStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pStroke.Parent = zeroCard

	local ownerLogo = Instance.new("ImageLabel")
	ownerLogo.Name = "OwnerLogo"
	ownerLogo.Size = UDim2.new(0, 16, 0, 16)
	ownerLogo.Position = UDim2.new(0.5, 0, 0.5, 0)
	ownerLogo.AnchorPoint = Vector2.new(0.5, 0.5)
	ownerLogo.BackgroundTransparency = 1
	ownerLogo.Image = "rbxassetid://" .. ownerLogoId
	ownerLogo.ScaleType = Enum.ScaleType.Fit
	ownerLogo.Parent = zeroCard

	local imgCorner = Instance.new("UICorner")
	imgCorner.CornerRadius = UDim.new(1, 0)
	imgCorner.Parent = ownerLogo

	table.insert(allPills, zeroCard)
	table.insert(allPillStrokes, pStroke)

	zeroText = Instance.new("TextLabel")
	zeroText.Visible = false
else
	zeroCard, zeroText = createPill("000", 40, "", 3, false)

	if userRole == "Donatur" then
		trialText.TextColor3 = Color3.fromRGB(255, 215, 0)
		zeroText.TextColor3 = Color3.fromRGB(255, 215, 0)
	elseif userRole == "Trial" then
		trialText.TextColor3 = Color3.fromRGB(60, 150, 255)
		zeroText.TextColor3 = Color3.fromRGB(60, 150, 255)
	end
end

local gamePill, gameText = createPill(getGameName(), 145, "83907651602856", 4, true)
local fpsPill, fpsText = createPill("0", 48, "87621836182790", 5, true)
local execPill, execText = createPill(detectedExecutor, 68, "76551269066313", 6, true)

-- PILL PRIVAT
local chatPill = Instance.new("TextButton")
chatPill.Name = "ChatPill"
chatPill.Size = UDim2.new(0, 32, 0, 22)
chatPill.BackgroundColor3 = DefaultPillBg
chatPill.BorderSizePixel = 0
chatPill.Text = ""
chatPill.AutoButtonColor = false
chatPill.LayoutOrder = 7
chatPill.Visible = false
chatPill.Parent = PillContainer

local cpCorner = Instance.new("UICorner")
cpCorner.CornerRadius = UDim.new(0, 5)
cpCorner.Parent = chatPill

local cpStroke = Instance.new("UIStroke")
cpStroke.Color = DefaultPillStroke
cpStroke.Thickness = 1
cpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cpStroke.Parent = chatPill
table.insert(allPills, chatPill)
table.insert(allPillStrokes, cpStroke)

local cpIcon = Instance.new("ImageLabel")
cpIcon.Size = UDim2.new(0, 16, 0, 16)
cpIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
cpIcon.AnchorPoint = Vector2.new(0.5, 0.5)
cpIcon.BackgroundTransparency = 1
cpIcon.Image = "rbxassetid://139991340829976"
cpIcon.ScaleType = Enum.ScaleType.Fit
cpIcon.Parent = chatPill

local cpIconCorner = Instance.new("UICorner")
cpIconCorner.CornerRadius = UDim.new(0, 4)
cpIconCorner.Parent = cpIcon

local chatPillDot = Instance.new("Frame")
chatPillDot.Name = "ChatRedDot"
chatPillDot.Size = UDim2.new(0, 8, 0, 8)
chatPillDot.Position = UDim2.new(1, -6, 0, -2)
chatPillDot.BackgroundColor3 = Colors.Red
chatPillDot.BorderSizePixel = 0
chatPillDot.Visible = false
chatPillDot.ZIndex = 10
chatPillDot.Parent = chatPill

local cpdCorner = Instance.new("UICorner")
cpdCorner.CornerRadius = UDim.new(1, 0)
cpdCorner.Parent = chatPillDot

_G.SetChatPillDot = function(active)
	if chatPillDot then chatPillDot.Visible = active end
end

task.spawn(function()
	while alive and task.wait(5) do
		local newName = getGameName()
		if gameText.Text ~= newName then
			gameText.Text = newName
		end
	end
end)

local function FormatTime(seconds)
	local d = math.floor(seconds / 86400)
	local h = math.floor((seconds % 86400) / 3600)
	local m = math.floor((seconds % 3600) / 60)

	if d > 0 then
		return string.format("%dd %dh %dm", d, h, m)
	elseif h > 0 then
		return string.format("%dh %dm", h, m)
	else
		return string.format("%dm", m)
	end
end

local function StartCountdown()
	if licenseConnection then licenseConnection:Disconnect() end

	licenseConnection = RunService.Heartbeat:Connect(function()
		local currentTimeMs = os.time() * 1000
		local timeLeftMs = expireTime - currentTimeMs

		if timeLeftMs > 0 then
			local timeLeftSec = math.floor(timeLeftMs / 1000)
			local formattedTime = FormatTime(timeLeftSec)

			if trialText and zeroText then
				trialText.Text = userRole
				if userRole ~= "Owner" then
					zeroText.Text = formattedTime
					if zeroCard then
						zeroCard.Size = UDim2.new(0, zeroText.TextBounds.X + 30, 0, 22)
					end
				end
			end
		else
			ForceDestroyAll()
		end
	end)
end
StartCountdown()

-- FIX: cek lisensi tidak mematikan UI kalau jaringan/Firebase error
task.spawn(function()
	while alive and task.wait(5) do
		if reqFunc then
			local gotResponse = false
			local isStillValid = false
			pcall(function()
				local urlOwner = DB .. "/owners/" .. player.Name .. ".json"
				local resOwner = reqFunc({ Url = urlOwner, Method = "GET" })
				if resOwner and (resOwner.StatusCode == 200 or resOwner.Status == 200) then
					gotResponse = true
					if HttpService:JSONDecode(resOwner.Body) == true then
						isStillValid = true
					end
				end

				if not isStillValid then
					local url = DB .. "/licenses/" .. player.Name .. ".json"
					local res = reqFunc({ Url = url, Method = "GET" })
					if res and (res.StatusCode == 200 or res.Status == 200) then
						gotResponse = true
						local data = HttpService:JSONDecode(res.Body)
						if type(data) == "table" and data.ExpireTime and data.ExpireTime > (os.time() * 1000) then
							isStillValid = true
						end
					end
				end
			end)

			-- Kalau tidak ada respons sama sekali (offline/error), anggap masih valid
			if gotResponse and not isStillValid then
				warn("[ZORX] Lisensi kamu telah dicabut / di-reset oleh Admin!")
				ForceDestroyAll()
				break
			end
		end
	end
end)

local AnnouncBtn = Instance.new("TextButton")
AnnouncBtn.Name = "AnnouncBtn"
AnnouncBtn.Size = UDim2.new(0, 24, 0, 24)
AnnouncBtn.Position = UDim2.new(1, -75, 0.5, -12)
AnnouncBtn.BackgroundTransparency = 1
AnnouncBtn.Text = ""
AnnouncBtn.AutoButtonColor = false
AnnouncBtn.Parent = TopBar

local AnnouncIcon = Instance.new("ImageLabel")
AnnouncIcon.Size = UDim2.new(0, 18, 0, 18)
AnnouncIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
AnnouncIcon.AnchorPoint = Vector2.new(0.5, 0.5)
AnnouncIcon.BackgroundTransparency = 1
AnnouncIcon.Image = "rbxassetid://86611648211571"
AnnouncIcon.ScaleType = Enum.ScaleType.Fit
AnnouncIcon.Parent = AnnouncBtn

UnreadDot = Instance.new("Frame")
UnreadDot.Name = "UnreadDot"
UnreadDot.Size = UDim2.new(0, 8, 0, 8)
UnreadDot.Position = UDim2.new(1, -6, 0, 0)
UnreadDot.BackgroundColor3 = Colors.Red
UnreadDot.BorderSizePixel = 0
UnreadDot.Visible = false
UnreadDot.ZIndex = 10
UnreadDot.Parent = AnnouncBtn
Instance.new("UICorner").Parent = UnreadDot

local MaximizeBtn = Instance.new("TextButton")
MaximizeBtn.Size = UDim2.new(0, 26, 0, 26)
MaximizeBtn.Position = UDim2.new(1, -50, 0.5, -13)
MaximizeBtn.BackgroundTransparency = 1
MaximizeBtn.Text = ""
MaximizeBtn.AutoButtonColor = false
MaximizeBtn.Parent = TopBar

local MaximizeIcon = Instance.new("ImageLabel")
MaximizeIcon.Size = UDim2.new(0, 16, 0, 16)
MaximizeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
MaximizeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
MaximizeIcon.BackgroundTransparency = 1
MaximizeIcon.Image = "rbxassetid://85264421376424"
MaximizeIcon.ImageColor3 = Color3.fromRGB(200, 200, 200)
MaximizeIcon.ScaleType = Enum.ScaleType.Fit
MaximizeIcon.Parent = MaximizeBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -25, 0.5, -13)
CloseBtn.BackgroundTransparency = 1
CloseBtn.Text = ""
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = TopBar

local CloseIcon = Instance.new("ImageLabel")
CloseIcon.Size = UDim2.new(0, 16, 0, 16)
CloseIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
CloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
CloseIcon.BackgroundTransparency = 1
CloseIcon.Image = "rbxassetid://85435035697164"
CloseIcon.ImageColor3 = Color3.fromRGB(200, 200, 200)
CloseIcon.ScaleType = Enum.ScaleType.Fit
CloseIcon.Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
	setUIOpen(false)
end)

MinimizeBtn.MouseButton1Click:Connect(function()
	setUIOpen(true)
end)

local isMaximized = false
MaximizeBtn.MouseButton1Click:Connect(function()
	isMaximized = not isMaximized

	if isMaximized then
		if userRole ~= "Owner" then
			Title.Visible = false
		else
			Title.Visible = true
			Title.TextTransparency = 0
		end
	else
		Title.Visible = true
		Title.TextTransparency = 0
	end

	for _, card in ipairs({avatarCard, nickCard, trialCard, zeroCard}) do
		if isMaximized then
			card.Visible = true
			card.BackgroundTransparency = 1
			TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 0
			}):Play()
		else
			card.Visible = false
			card.BackgroundTransparency = 1
		end
	end

	TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = isMaximized and UDim2.new(0, 620, 0, 390) or UDim2.new(0, 480, 0, 300),
		Position = UDim2.new(0.5, 0, 0.5, 0)
	}):Play()
end)

local frameCount = 0
local lastTime = tick()
fpsConnection = RunService.RenderStepped:Connect(function()
	frameCount = frameCount + 1
	if tick() - lastTime >= 1 then
		fpsText.Text = tostring(frameCount)
		frameCount = 0
		lastTime = tick()
	end
end)

local TopDivider = Instance.new("Frame")
TopDivider.Name = "TopDivider"
TopDivider.Size = UDim2.new(1, 0, 0, 1)
TopDivider.Position = UDim2.new(0, 0, 0, 32)
TopDivider.BackgroundColor3 = DefaultBorder
TopDivider.BorderSizePixel = 0
TopDivider.Parent = Main

local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 120, 1, -33)
Sidebar.Position = UDim2.new(0, 0, 0, 33)
Sidebar.BackgroundColor3 = Colors.Sidebar
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main

local SidebarCorner = Instance.new("UICorner")
SidebarCorner.CornerRadius = UDim.new(0, 10)
SidebarCorner.Parent = Sidebar

local SidebarPad = Instance.new("UIPadding")
SidebarPad.PaddingTop = UDim.new(0, 8)
SidebarPad.PaddingLeft = UDim.new(0, 6)
SidebarPad.PaddingRight = UDim.new(0, 6)
SidebarPad.PaddingBottom = UDim.new(0, 8)
SidebarPad.Parent = Sidebar

local SearchContainer = Instance.new("Frame")
SearchContainer.Name = "SearchContainer"
SearchContainer.Size = UDim2.new(1, 0, 0, 26)
SearchContainer.BackgroundColor3 = Colors.Slot
SearchContainer.BorderSizePixel = 0
SearchContainer.Parent = Sidebar

local SearchCorner = Instance.new("UICorner")
SearchCorner.CornerRadius = UDim.new(0, 5)
SearchCorner.Parent = SearchContainer

local SearchStroke = Instance.new("UIStroke")
SearchStroke.Color = DefaultBorder
SearchStroke.Thickness = 1
SearchStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
SearchStroke.Parent = SearchContainer
registerBorder(SearchStroke)

local SearchIcon = Instance.new("ImageLabel")
SearchIcon.Size = UDim2.new(0, 12, 0, 12)
SearchIcon.Position = UDim2.new(0, 6, 0.5, -6)
SearchIcon.BackgroundTransparency = 1
SearchIcon.Image = "rbxassetid://91301384227473"
SearchIcon.ImageColor3 = Colors.SubText
SearchIcon.ScaleType = Enum.ScaleType.Fit
SearchIcon.Parent = SearchContainer

local SearchBox = Instance.new("TextBox")
SearchBox.Name = "SearchBox"
SearchBox.Size = UDim2.new(1, -24, 1, 0)
SearchBox.Position = UDim2.new(0, 22, 0, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Text = ""
SearchBox.PlaceholderText = "Search..."
SearchBox.PlaceholderColor3 = Colors.SubText
SearchBox.TextColor3 = Colors.Text
SearchBox.Font = Enum.Font.Gotham
SearchBox.TextSize = 10
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = SearchContainer

local SidebarButtonContainer = Instance.new("Frame")
SidebarButtonContainer.Name = "ButtonContainer"
SidebarButtonContainer.Size = UDim2.new(1, 0, 1, -66)
SidebarButtonContainer.Position = UDim2.new(0, 0, 0, 34)
SidebarButtonContainer.BackgroundTransparency = 1
SidebarButtonContainer.ClipsDescendants = true
SidebarButtonContainer.Parent = Sidebar

local SidebarList = Instance.new("UIListLayout")
SidebarList.SortOrder = Enum.SortOrder.LayoutOrder
SidebarList.Padding = UDim.new(0, 2)
SidebarList.Parent = SidebarButtonContainer

local SidebarDivider = Instance.new("Frame")
SidebarDivider.Name = "SidebarDivider"
SidebarDivider.Size = UDim2.new(0, 1, 1, -33)
SidebarDivider.Position = UDim2.new(0, 120, 0, 33)
SidebarDivider.BackgroundColor3 = DefaultBorder
SidebarDivider.BorderSizePixel = 0
SidebarDivider.Parent = Main

local DiscordPill = Instance.new("TextButton")
DiscordPill.Name = "DiscordPill"
DiscordPill.Size = UDim2.new(1, 0, 0, 26)
DiscordPill.Position = UDim2.new(0, 0, 1, -26)
DiscordPill.BackgroundColor3 = DefaultPillBg
DiscordPill.BorderSizePixel = 0
DiscordPill.Text = ""
DiscordPill.AutoButtonColor = false
DiscordPill.Parent = Sidebar

local dpCorner = Instance.new("UICorner")
dpCorner.CornerRadius = UDim.new(0, 5)
dpCorner.Parent = DiscordPill

local dpStroke = Instance.new("UIStroke")
dpStroke.Color = DefaultPillStroke
dpStroke.Thickness = 1
dpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
dpStroke.Parent = DiscordPill

local DiscordIcon = Instance.new("ImageLabel")
DiscordIcon.Size = UDim2.new(0, 14, 0, 14)
DiscordIcon.Position = UDim2.new(0, 6, 0.5, -7)
DiscordIcon.BackgroundTransparency = 1
DiscordIcon.Image = "rbxassetid://98671378613860"
DiscordIcon.ScaleType = Enum.ScaleType.Fit
DiscordIcon.Parent = DiscordPill

local DiscordTitle = Instance.new("TextLabel")
DiscordTitle.Size = UDim2.new(1, -26, 0, 11)
DiscordTitle.Position = UDim2.new(0, 24, 0, 2)
DiscordTitle.BackgroundTransparency = 1
DiscordTitle.Text = "Discord"
DiscordTitle.TextColor3 = DefaultPillText
DiscordTitle.Font = Enum.Font.GothamBold
DiscordTitle.TextSize = 9
DiscordTitle.TextXAlignment = Enum.TextXAlignment.Left
DiscordTitle.TextTruncate = Enum.TextTruncate.AtEnd
DiscordTitle.Parent = DiscordPill

local DiscordLink = Instance.new("TextLabel")
DiscordLink.Size = UDim2.new(1, -26, 0, 10)
DiscordLink.Position = UDim2.new(0, 24, 0, 13)
DiscordLink.BackgroundTransparency = 1
DiscordLink.Text = "discord.gg/cvWW5DBZKR"
DiscordLink.TextColor3 = Color3.fromRGB(140, 140, 150)
DiscordLink.Font = Enum.Font.Gotham
DiscordLink.TextSize = 7
DiscordLink.TextXAlignment = Enum.TextXAlignment.Left
DiscordLink.TextTruncate = Enum.TextTruncate.AtEnd
DiscordLink.Parent = DiscordPill

table.insert(allPills, DiscordPill)
table.insert(allPillStrokes, dpStroke)
table.insert(allPillTexts, DiscordTitle)

DiscordPill.MouseEnter:Connect(function()
	TweenService:Create(DiscordPill, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(45, 45, 55) }):Play()
end)
DiscordPill.MouseLeave:Connect(function()
	if RainbowActive then return end
	local theme = ThemeColors[ActiveTheme]
	TweenService:Create(DiscordPill, TweenInfo.new(0.15), { BackgroundColor3 = theme.bg }):Play()
end)

DiscordPill.MouseButton1Click:Connect(function()
	pcall(function()
		if setclipboard then
			setclipboard("https://discord.gg/3MrpqYycs")
		elseif toclipboard then
			toclipboard("https://discord.gg/3MrpqYycs")
		end
	end)
end)

local Content = Instance.new("Frame")
Content.Name = "Content"
Content.Size = UDim2.new(1, -121, 1, -33)
Content.Position = UDim2.new(0, 121, 0, 33)
Content.BackgroundColor3 = Colors.Panel
Content.BorderSizePixel = 0
Content.ClipsDescendants = true
Content.Parent = Main

local ContentCorner = Instance.new("UICorner")
ContentCorner.CornerRadius = UDim.new(0, 10)
ContentCorner.Parent = Content

local WatermarkLogo = Instance.new("ImageLabel")
WatermarkLogo.Name = "WatermarkLogo"
WatermarkLogo.Size = UDim2.new(0, 240, 0, 240)
WatermarkLogo.Position = UDim2.new(0.5, 0, 0.5, 0)
WatermarkLogo.AnchorPoint = Vector2.new(0.5, 0.5)
WatermarkLogo.BackgroundTransparency = 1
WatermarkLogo.Image = "rbxassetid://134572030759999"
WatermarkLogo.ImageTransparency = 0.88
WatermarkLogo.ScaleType = Enum.ScaleType.Fit
WatermarkLogo.ZIndex = 1
WatermarkLogo.Parent = Content

task.spawn(function()
	if reqFunc then
		pcall(function()
			local res = reqFunc({ Url = DB .. "/info/WatermarkId.json", Method = "GET" })
			if res and (res.StatusCode == 200 or res.Status == 200) then
				local wmId = HttpService:JSONDecode(res.Body)
				if wmId and wmId ~= "" and wmId ~= "null" then
					WatermarkLogo.Image = "rbxassetid://" .. tostring(wmId)
				end
			end
		end)
	end
end)

local Scroll = Instance.new("ScrollingFrame")
Scroll.Name = "Scroll"
Scroll.Size = UDim2.new(1, -12, 1, -10)
Scroll.Position = UDim2.new(0, 6, 0, 5)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.ScrollBarImageColor3 = Colors.Stroke
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.ZIndex = 2
Scroll.Parent = Content

local ScrollPad = Instance.new("UIPadding")
ScrollPad.PaddingTop = UDim.new(0, 6)
ScrollPad.PaddingRight = UDim.new(0, 2)
ScrollPad.PaddingLeft = UDim.new(0, 2)
ScrollPad.Parent = Scroll

local ScrollList = Instance.new("UIListLayout")
ScrollList.SortOrder = Enum.SortOrder.LayoutOrder
ScrollList.Padding = UDim.new(0, 8)
ScrollList.Parent = Scroll

local sidebarButtons = {}
local activeTab = nil

local function clearContent()
	if Scroll then
		for _, child in pairs(Scroll:GetChildren()) do
			if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
				child:Destroy()
			end
		end
	end
	if PopupLayer then
		for _, child in pairs(PopupLayer:GetChildren()) do
			child.Visible = false
		end
	end
end

-- ============================================================
-- LIVE CHAT SYSTEM
-- ============================================================
local chatMessages = {}
local currentPrivateTarget = nil
local currentPrivateTargetId = nil
local isInPrivateMode = false
local privateChatHistory = {}
local pendingIncoming = {}
local activeIncomingList = {}
local lastPrivateSeen = {}
local chatUI = nil

_G.IsInPrivateMode = function() return isInPrivateMode end
_G.GetPrivateTarget = function() return currentPrivateTarget end

-- ============================================================
-- RENDER INCOMING CARDS
-- ============================================================
local function renderIncomingCards()
	if not chatUI or not chatUI.incomingList then return end
	local list = chatUI.incomingList
	local panel = chatUI.privatePanel

	for _, child in pairs(list:GetChildren()) do
		if child:IsA("Frame") and child.Name == "IncomingCard" then
			child:Destroy()
		end
	end

	local hasAny = false
	local count = 0
	for i, targetName in ipairs(activeIncomingList) do
		local info = pendingIncoming[targetName]
		if not info and privateChatHistory[targetName] and #privateChatHistory[targetName] > 0 then
			local lastMsg = privateChatHistory[targetName][#privateChatHistory[targetName]]
			info = {
				Sender = lastMsg.Sender,
				SenderId = lastMsg.SenderId,
				Message = lastMsg.Message,
				Time = lastMsg.Time
			}
		end

		if info then
			hasAny = true
			count += 1

			local card = Instance.new("Frame")
			card.Name = "IncomingCard"
			card.Size = UDim2.new(1, 0, 0, 38)
			card.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
			card.BorderSizePixel = 0
			card.LayoutOrder = i
			card.Parent = list

			local cardCorner = Instance.new("UICorner")
			cardCorner.CornerRadius = UDim.new(0, 4)
			cardCorner.Parent = card

			local cardStroke = Instance.new("UIStroke")
			cardStroke.Color = Color3.fromRGB(50, 50, 55)
			cardStroke.Thickness = 1
			cardStroke.Parent = card

			local avatar = Instance.new("ImageLabel")
			avatar.Size = UDim2.new(0, 28, 0, 28)
			avatar.Position = UDim2.new(0, 5, 0.5, -14)
			avatar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
			avatar.BorderSizePixel = 0
			avatar.ScaleType = Enum.ScaleType.Crop
			avatar.Parent = card
			setAvatar(avatar, info.SenderId or 1)
			Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -45, 0, 12)
			nameLbl.Position = UDim2.new(0, 38, 0, 4)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Text = targetName
			nameLbl.TextColor3 = Color3.fromRGB(100, 255, 100)
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 9
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.Parent = card

			local msgLbl = Instance.new("TextLabel")
			msgLbl.Size = UDim2.new(1, -45, 0, 12)
			msgLbl.Position = UDim2.new(0, 38, 0, 18)
			msgLbl.BackgroundTransparency = 1
			msgLbl.Text = info.Message or "Pesan..."
			msgLbl.TextColor3 = Color3.fromRGB(140, 140, 150)
			msgLbl.Font = Enum.Font.Gotham
			msgLbl.TextSize = 7.5
			msgLbl.TextXAlignment = Enum.TextXAlignment.Left
			msgLbl.TextTruncate = Enum.TextTruncate.AtEnd
			msgLbl.Parent = card

			local openBtn = Instance.new("TextButton")
			openBtn.Size = UDim2.new(1, 0, 1, 0)
			openBtn.BackgroundTransparency = 1
			openBtn.Text = ""
			openBtn.AutoButtonColor = false
			openBtn.Parent = card

			openBtn.MouseButton1Click:Connect(function()
				if _G.EnterPrivateMode then
					_G.EnterPrivateMode(targetName, info.SenderId)
				end
			end)
		end
	end

	if chatUI.defaultNoPrivate then
		chatUI.defaultNoPrivate.Visible = not hasAny
	end
	if chatUI.incomingScroll then
		chatUI.incomingScroll.Visible = hasAny
	end

	local baseH = 105
	local cardHeight = 42
	local targetH = baseH

	if count >= 2 then
		targetH = baseH + (cardHeight * (count - 1))
		if count > 3 then
			targetH = baseH + (cardHeight * 2)
		end
	end

	if panel then
		TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 190, 0, targetH)
		}):Play()
	end
end

_G.RenderIncomingCards = renderIncomingCards

local function closeChatPanel()
	if chatUI and chatUI.privatePanel then
		chatUI.privatePanel.Visible = false
	end
end
PanelRegistry.ChatCloseFn = closeChatPanel

_G.ToggleChatPanelFromPill = function()
	if PanelRegistry.AnnouncementPanel then
		PanelRegistry.AnnouncementPanel.Visible = false
		PanelRegistry.AnnouncementPanel.Size = UDim2.new(0, 260, 0, 42)
	end

	if not chatUI or not chatUI.privatePanel then return end

	local newVisible = not chatUI.privatePanel.Visible
	chatUI.privatePanel.Visible = newVisible

	if newVisible then
		renderIncomingCards()
	end
end

local function loadLiveChat()
	clearContent()

	local chatContainer = Instance.new("Frame")
	chatContainer.Name = "ChatContainer"
	chatContainer.Size = UDim2.new(1, 0, 1, 0)
	chatContainer.BackgroundTransparency = 1
	chatContainer.Parent = Scroll

	-- HEADER PRIVATE MODE
	local privateHeader = Instance.new("Frame")
	privateHeader.Name = "PrivateHeader"
	privateHeader.Size = UDim2.new(1, 0, 0, 38)
	privateHeader.Position = UDim2.new(0, 0, 0, 0)
	privateHeader.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
	privateHeader.BorderSizePixel = 0
	privateHeader.Visible = isInPrivateMode
	privateHeader.ZIndex = 5
	privateHeader.Parent = chatContainer

	local phCorner = Instance.new("UICorner")
	phCorner.CornerRadius = UDim.new(0, 6)
	phCorner.Parent = privateHeader

	local phStroke = Instance.new("UIStroke")
	phStroke.Color = DefaultBorder
	phStroke.Thickness = 1
	phStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	phStroke.Parent = privateHeader
	registerBorder(phStroke)

	local phAvatar = Instance.new("ImageLabel")
	phAvatar.Size = UDim2.new(0, 26, 0, 26)
	phAvatar.Position = UDim2.new(0, 8, 0.5, -13)
	phAvatar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	phAvatar.BorderSizePixel = 0
	phAvatar.ScaleType = Enum.ScaleType.Crop
	phAvatar.Parent = privateHeader

	local phAvCorner = Instance.new("UICorner")
	phAvCorner.CornerRadius = UDim.new(1, 0)
	phAvCorner.Parent = phAvatar

	local phName = Instance.new("TextLabel")
	phName.Size = UDim2.new(1, -100, 0, 14)
	phName.Position = UDim2.new(0, 42, 0, 5)
	phName.BackgroundTransparency = 1
	phName.Text = currentPrivateTarget and ("Chatting with " .. currentPrivateTarget) or "Private Chat"
	phName.TextColor3 = Colors.Text
	phName.Font = Enum.Font.GothamBold
	phName.TextSize = 11
	phName.TextXAlignment = Enum.TextXAlignment.Left
	phName.Parent = privateHeader

	local phSub = Instance.new("TextLabel")
	phSub.Size = UDim2.new(1, -100, 0, 12)
	phSub.Position = UDim2.new(0, 42, 0, 20)
	phSub.BackgroundTransparency = 1
	phSub.Text = "Private mode aktif"
	phSub.TextColor3 = Color3.fromRGB(140, 140, 150)
	phSub.Font = Enum.Font.Gotham
	phSub.TextSize = 9
	phSub.TextXAlignment = Enum.TextXAlignment.Left
	phSub.Parent = privateHeader

	local closePrivateBtn = Instance.new("TextButton")
	closePrivateBtn.Size = UDim2.new(0, 26, 0, 26)
	closePrivateBtn.Position = UDim2.new(1, -34, 0.5, -13)
	closePrivateBtn.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
	closePrivateBtn.BorderSizePixel = 0
	closePrivateBtn.Text = ""
	closePrivateBtn.AutoButtonColor = false
	closePrivateBtn.ZIndex = 6
	closePrivateBtn.Parent = privateHeader

	local cpBtnCorner = Instance.new("UICorner")
	cpBtnCorner.CornerRadius = UDim.new(0, 4)
	cpBtnCorner.Parent = closePrivateBtn

	local cpBtnIcon = Instance.new("ImageLabel")
	cpBtnIcon.Size = UDim2.new(0, 10, 0, 10)
	cpBtnIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
	cpBtnIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	cpBtnIcon.BackgroundTransparency = 1
	cpBtnIcon.Image = "rbxassetid://85435035697164"
	cpBtnIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
	cpBtnIcon.ScaleType = Enum.ScaleType.Fit
	cpBtnIcon.Parent = closePrivateBtn

	-- PANEL INCOMING MESSAGE
	local privatePanel = Instance.new("Frame")
	privatePanel.Name = "PrivatePanel"
	privatePanel.Size = UDim2.new(0, 190, 0, 105)
	privatePanel.Position = UDim2.new(1, -196, 0, 5)
	privatePanel.BackgroundColor3 = Color3.fromRGB(22, 22, 27)
	privatePanel.Visible = false
	privatePanel.ZIndex = 10
	privatePanel.Parent = chatContainer

	PanelRegistry.ChatPanel = privatePanel

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 6)
	pCorner.Parent = privatePanel

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = Color3.fromRGB(50, 50, 55)
	pStroke.Parent = privatePanel
	registerBorder(pStroke)

	local titleIncoming = Instance.new("TextLabel")
	titleIncoming.Size = UDim2.new(1, -12, 0, 16)
	titleIncoming.Position = UDim2.new(0, 6, 0, 6)
	titleIncoming.BackgroundTransparency = 1
	titleIncoming.Text = "Incoming messages"
	titleIncoming.TextColor3 = Color3.fromRGB(140, 140, 150)
	titleIncoming.Font = Enum.Font.GothamBold
	titleIncoming.TextSize = 9
	titleIncoming.TextXAlignment = Enum.TextXAlignment.Center
	titleIncoming.Parent = privatePanel

	local titleDivider = Instance.new("Frame")
	titleDivider.Size = UDim2.new(1, -12, 0, 1)
	titleDivider.Position = UDim2.new(0, 6, 0, 26)
	titleDivider.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
	titleDivider.BorderSizePixel = 0
	titleDivider.Parent = privatePanel

	local innerBox = Instance.new("Frame")
	innerBox.Size = UDim2.new(1, -12, 1, -34)
	innerBox.Position = UDim2.new(0, 6, 0, 30)
	innerBox.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
	innerBox.BorderSizePixel = 0
	innerBox.Parent = privatePanel

	local ibCorner = Instance.new("UICorner")
	ibCorner.CornerRadius = UDim.new(0, 4)
	ibCorner.Parent = innerBox

	local ibStroke = Instance.new("UIStroke")
	ibStroke.Color = Color3.fromRGB(50, 50, 55)
	ibStroke.Thickness = 1
	ibStroke.Parent = innerBox

	local defaultNoPrivate = Instance.new("Frame")
	defaultNoPrivate.Size = UDim2.new(1, 0, 1, 0)
	defaultNoPrivate.BackgroundTransparency = 1
	defaultNoPrivate.Visible = true
	defaultNoPrivate.Parent = innerBox

	local iconEnvelope = Instance.new("ImageLabel")
	iconEnvelope.Size = UDim2.new(0, 26, 0, 26)
	iconEnvelope.Position = UDim2.new(0, 8, 0.5, -13)
	iconEnvelope.BackgroundTransparency = 1
	iconEnvelope.Image = "rbxassetid://139991340829976"
	iconEnvelope.ScaleType = Enum.ScaleType.Fit
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 6)
	iconCorner.Parent = iconEnvelope
	iconEnvelope.Parent = defaultNoPrivate

	local txtNoPrivate = Instance.new("TextLabel")
	txtNoPrivate.Size = UDim2.new(1, -38, 0, 12)
	txtNoPrivate.Position = UDim2.new(0, 38, 0, 12)
	txtNoPrivate.BackgroundTransparency = 1
	txtNoPrivate.Text = "No privat massage yet."
	txtNoPrivate.TextColor3 = Color3.fromRGB(180, 180, 190)
	txtNoPrivate.Font = Enum.Font.GothamBold
	txtNoPrivate.TextSize = 8
	txtNoPrivate.TextXAlignment = Enum.TextXAlignment.Left
	txtNoPrivate.Parent = defaultNoPrivate

	local txtTapPrivate = Instance.new("TextLabel")
	txtTapPrivate.Size = UDim2.new(1, -38, 0, 10)
	txtTapPrivate.Position = UDim2.new(0, 38, 0, 26)
	txtTapPrivate.BackgroundTransparency = 1
	txtTapPrivate.Text = "Waiting for chat..."
	txtTapPrivate.TextColor3 = Color3.fromRGB(120, 120, 130)
	txtTapPrivate.Font = Enum.Font.Gotham
	txtTapPrivate.TextSize = 7
	txtTapPrivate.TextXAlignment = Enum.TextXAlignment.Left
	txtTapPrivate.Parent = defaultNoPrivate

	local incomingScroll = Instance.new("ScrollingFrame")
	incomingScroll.Name = "IncomingScroll"
	incomingScroll.Size = UDim2.new(1, -4, 1, -4)
	incomingScroll.Position = UDim2.new(0, 2, 0, 2)
	incomingScroll.BackgroundTransparency = 1
	incomingScroll.BorderSizePixel = 0
	incomingScroll.ScrollBarThickness = 3
	incomingScroll.ScrollBarImageColor3 = Color3.fromRGB(50, 50, 55)
	incomingScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	incomingScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	incomingScroll.Visible = false
	incomingScroll.Parent = innerBox

	local incomingList = Instance.new("Frame")
	incomingList.Name = "IncomingList"
	incomingList.Size = UDim2.new(1, 0, 0, 0)
	incomingList.BackgroundTransparency = 1
	incomingList.AutomaticSize = Enum.AutomaticSize.Y
	incomingList.Parent = incomingScroll

	local incomingListLayout = Instance.new("UIListLayout")
	incomingListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	incomingListLayout.Padding = UDim.new(0, 4)
	incomingListLayout.Parent = incomingList

	local privateRedDot = Instance.new("Frame")
	privateRedDot.Size = UDim2.new(0, 8, 0, 8)
	privateRedDot.Position = UDim2.new(1, -10, 0, 4)
	privateRedDot.BackgroundColor3 = Colors.Red
	privateRedDot.BorderSizePixel = 0
	privateRedDot.Visible = false
	privateRedDot.Parent = privatePanel

	local prdCorner = Instance.new("UICorner")
	prdCorner.CornerRadius = UDim.new(1, 0)
	prdCorner.Parent = privateRedDot

	-- AREA PESAN (FIX: ukuran konsisten dengan tinggi input 34 + margin 6)
	local msgScroll = Instance.new("ScrollingFrame")
	msgScroll.Name = "MsgScroll"
	msgScroll.Size = isInPrivateMode and UDim2.new(1, 0, 1, -88) or UDim2.new(1, 0, 1, -46)
	msgScroll.Position = isInPrivateMode and UDim2.new(0, 0, 0, 42) or UDim2.new(0, 0, 0, 0)
	msgScroll.BackgroundTransparency = 1
	msgScroll.BorderSizePixel = 0
	msgScroll.ScrollBarThickness = 4
	msgScroll.ScrollBarImageColor3 = Colors.Stroke
	msgScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	msgScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	msgScroll.ZIndex = 2
	msgScroll.Parent = chatContainer

	local msgList = Instance.new("UIListLayout")
	msgList.SortOrder = Enum.SortOrder.LayoutOrder
	msgList.Padding = UDim.new(0, 6)
	msgList.Parent = msgScroll

	local msgPad = Instance.new("UIPadding")
	msgPad.PaddingTop = UDim.new(0, 4)
	msgPad.PaddingRight = UDim.new(0, 4)
	msgPad.Parent = msgScroll

	-- INPUT
	local inputFrame = Instance.new("Frame")
	inputFrame.Name = "InputFrame"
	inputFrame.Size = UDim2.new(1, 0, 0, 34)
	inputFrame.Position = UDim2.new(0, 0, 1, -6)
	inputFrame.AnchorPoint = Vector2.new(0, 1)
	inputFrame.BackgroundColor3 = Colors.Slot
	inputFrame.BorderSizePixel = 0
	inputFrame.ZIndex = 5
	inputFrame.Parent = chatContainer

	local inCorner = Instance.new("UICorner")
	inCorner.CornerRadius = UDim.new(0, 6)
	inCorner.Parent = inputFrame

	local inStroke = Instance.new("UIStroke")
	inStroke.Color = ThemeColors[ActiveTheme].border
	inStroke.Thickness = 1
	inStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	inStroke.Parent = inputFrame
	registerBorder(inStroke)

	local chatBox = Instance.new("TextBox")
	chatBox.Size = UDim2.new(1, -50, 1, 0)
	chatBox.Position = UDim2.new(0, 8, 0, 0)
	chatBox.BackgroundTransparency = 1
	chatBox.Text = ""
	chatBox.PlaceholderText = isInPrivateMode and ("Message @" .. tostring(currentPrivateTarget) .. "...") or "Message #general /help"
	chatBox.PlaceholderColor3 = Colors.SubText
	chatBox.TextColor3 = Colors.Text
	chatBox.Font = Enum.Font.Gotham
	chatBox.TextSize = 11
	chatBox.TextXAlignment = Enum.TextXAlignment.Left
	chatBox.ClearTextOnFocus = false
	chatBox.Parent = inputFrame

	local sendBtn = Instance.new("ImageButton")
	sendBtn.Size = UDim2.new(0, 24, 0, 24)
	sendBtn.Position = UDim2.new(1, -32, 0.5, -12)
	sendBtn.BackgroundColor3 = ThemeColors[ActiveTheme].border
	sendBtn.BorderSizePixel = 0
	sendBtn.Image = "rbxassetid://103326784032850"
	sendBtn.ScaleType = Enum.ScaleType.Fit
	sendBtn.AutoButtonColor = false
	sendBtn.ZIndex = 6
	sendBtn.Parent = inputFrame

	local sbCorner = Instance.new("UICorner")
	sbCorner.CornerRadius = UDim.new(0, 4)
	sbCorner.Parent = sendBtn

	chatUI = {
		chatContainer = chatContainer,
		msgScroll = msgScroll,
		privateHeader = privateHeader,
		privatePanel = privatePanel,
		privateRedDot = privateRedDot,
		defaultNoPrivate = defaultNoPrivate,
		iconEnvelope = iconEnvelope,
		chatBox = chatBox,
		incomingList = incomingList,
		incomingScroll = incomingScroll,
	}

	renderIncomingCards()

	local renderMessages

	local function enterPrivateMode(targetNameStr, targetId)
		if not targetNameStr or targetNameStr == "" then return end
		currentPrivateTarget = targetNameStr
		currentPrivateTargetId = targetId
		isInPrivateMode = true

		local already = false
		for _, t in ipairs(activeIncomingList) do
			if t == targetNameStr then already = true break end
		end
		if not already then
			table.insert(activeIncomingList, targetNameStr)
		end

		privateHeader.Visible = true
		phName.Text = "Chatting with " .. targetNameStr

		if targetId then
			setAvatar(phAvatar, targetId)
		else
			phAvatar.Image = ""
		end

		msgScroll.Position = UDim2.new(0, 0, 0, 42)
		msgScroll.Size = UDim2.new(1, 0, 1, -88)

		chatBox.PlaceholderText = "Message @" .. targetNameStr .. "..."

		if _G.SetChatPillDot then _G.SetChatPillDot(false) end
		renderIncomingCards()
		renderMessages()
	end

	local function exitPrivateMode()
		isInPrivateMode = false
		privateHeader.Visible = false
		msgScroll.Position = UDim2.new(0, 0, 0, 0)
		msgScroll.Size = UDim2.new(1, 0, 1, -46)
		chatBox.PlaceholderText = "Message #general /help"

		currentPrivateTarget = nil
		currentPrivateTargetId = nil

		renderIncomingCards()
		renderMessages()
	end

	_G.EnterPrivateMode = enterPrivateMode
	_G.ExitPrivateMode = exitPrivateMode

	closePrivateBtn.MouseButton1Click:Connect(function()
		exitPrivateMode()
	end)

	renderMessages = function()
		for _, child in pairs(msgScroll:GetChildren()) do
			if child:IsA("Frame") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local messagesToRender = chatMessages
		if isInPrivateMode and currentPrivateTarget then
			messagesToRender = privateChatHistory[currentPrivateTarget] or {}
		end

		table.sort(messagesToRender, function(a, b) return (a.Time or 0) < (b.Time or 0) end)

		for i, msgData in ipairs(messagesToRender) do
			local isMe = (msgData.Sender == player.Name)
			local msgFrame = Instance.new("Frame")
			msgFrame.Size = UDim2.new(1, 0, 0, 0)
			msgFrame.AutomaticSize = Enum.AutomaticSize.Y
			msgFrame.BackgroundTransparency = 1
			msgFrame.LayoutOrder = i
			msgFrame.Parent = msgScroll

			local senderId = msgData.SenderId or 1
			local avatarImg = Instance.new("ImageLabel")
			avatarImg.Size = UDim2.new(0, 24, 0, 24)
			avatarImg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
			avatarImg.BorderSizePixel = 0
			avatarImg.ScaleType = Enum.ScaleType.Crop
			avatarImg.Parent = msgFrame
			setAvatar(avatarImg, senderId)
			Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

			local hash = 0
			for j = 1, #msgData.Sender do hash = hash + string.byte(msgData.Sender, j) end
			local hue = (hash % 100) / 100

			local nameBtn = Instance.new("TextButton")
			nameBtn.Size = UDim2.new(1, -32, 0, 14)
			nameBtn.Position = UDim2.new(0, 32, 0, 0)
			nameBtn.BackgroundTransparency = 1
			nameBtn.Text = msgData.Sender
			nameBtn.TextColor3 = isMe and Color3.fromRGB(100, 255, 100) or Color3.fromHSV(hue, 0.7, 1)
			nameBtn.Font = Enum.Font.GothamBold
			nameBtn.TextSize = 10
			nameBtn.TextXAlignment = Enum.TextXAlignment.Left
			nameBtn.AutoButtonColor = false
			nameBtn.Parent = msgFrame

			if not isMe then
				nameBtn.MouseButton1Click:Connect(function()
					enterPrivateMode(msgData.Sender, senderId)
				end)
			end

			local textLbl = Instance.new("TextLabel")
			textLbl.Size = UDim2.new(1, -32, 0, 0)
			textLbl.Position = UDim2.new(0, 32, 0, 14)
			textLbl.AutomaticSize = Enum.AutomaticSize.Y
			textLbl.BackgroundTransparency = 1
			textLbl.Text = msgData.Message
			textLbl.TextColor3 = Colors.Text
			textLbl.Font = Enum.Font.Gotham
			textLbl.TextSize = 11
			textLbl.TextWrapped = true
			textLbl.TextXAlignment = Enum.TextXAlignment.Left
			textLbl.Parent = msgFrame
		end

		task.defer(function()
			if msgScroll and msgScroll.Parent then
				msgScroll.CanvasPosition = Vector2.new(0, msgScroll.AbsoluteCanvasSize.Y)
			end
		end)
	end

	sendBtn.MouseButton1Click:Connect(function()
		local text = chatBox.Text:gsub("^%s*(.-)%s*$", "%1")
		if text == "" or #text > 100 then return end
		chatBox.Text = ""

		if isInPrivateMode and currentPrivateTarget then
			if reqFunc then
				task.spawn(function()
					pcall(function()
						local privKey = tostring(os.time()) .. player.UserId
						local url = DB .. "/private/" .. tostring(currentPrivateTarget) .. "/" .. privKey .. ".json"
						reqFunc({
							Url = url,
							Method = "PUT",
							Headers = { ["Content-Type"] = "application/json" },
							Body = HttpService:JSONEncode({
								Sender = player.Name,
								SenderId = player.UserId,
								Target = currentPrivateTarget,
								Message = text,
								Time = os.time()
							})
						})
					end)
				end)
			end
			privateChatHistory[currentPrivateTarget] = privateChatHistory[currentPrivateTarget] or {}
			table.insert(privateChatHistory[currentPrivateTarget], {
				Sender = player.Name,
				SenderId = player.UserId,
				Message = text,
				Time = os.time()
			})
			renderMessages()
		else
			if reqFunc then
				task.spawn(function()
					pcall(function()
						local url = DB .. "/chat/public/General/" .. tostring(os.time()) .. player.UserId .. ".json"
						reqFunc({
							Url = url,
							Method = "PUT",
							Headers = { ["Content-Type"] = "application/json" },
							Body = HttpService:JSONEncode({
								Sender = player.Name,
								SenderId = player.UserId,
								Message = text,
								Time = os.time()
							})
						})
					end)
				end)
			end
		end
	end)

	local function fetchChat()
		if not reqFunc then return end

		if not isInPrivateMode then
			pcall(function()
				local url = DB .. "/chat/public/General.json"
				local res = reqFunc({ Url = url, Method = "GET" })
				if res and (res.StatusCode == 200 or res.Status == 200) then
					local data = HttpService:JSONDecode(res.Body)
					local newMessages = {}
					if type(data) == "table" then
						for _, v in pairs(data) do
							if type(v) == "table" and v.Sender and v.Message then
								if v.Time and (os.time() - v.Time) < 3600 then
									table.insert(newMessages, v)
								end
							end
						end
					end
					table.sort(newMessages, function(a, b) return (a.Time or 0) < (b.Time or 0) end)
					if #newMessages > 50 then
						local temp = {}
						for i = #newMessages - 49, #newMessages do
							table.insert(temp, newMessages[i])
						end
						newMessages = temp
					end
					chatMessages = newMessages
					renderMessages()
				end
			end)
		end

		-- FIX: ambil hanya pesan privat untuk kita (bukan seluruh node private)
		pcall(function()
			local url = DB .. "/private/" .. player.Name .. ".json"
			local res = reqFunc({ Url = url, Method = "GET" })
			if res and (res.StatusCode == 200 or res.Status == 200) then
				local msgs = HttpService:JSONDecode(res.Body)
				if type(msgs) == "table" then
					for _, v in pairs(msgs) do
						if type(v) == "table" and v.Sender and v.Message then
							local key = tostring(v.Time or 0) .. "|" .. tostring(v.Sender) .. "|" .. tostring(v.Message)
							if not lastPrivateSeen[key] then
								lastPrivateSeen[key] = true
								local other = v.Sender
								privateChatHistory[other] = privateChatHistory[other] or {}
								table.insert(privateChatHistory[other], {
									Sender = v.Sender,
									SenderId = v.SenderId,
									Message = v.Message,
									Time = v.Time
								})

								pendingIncoming[other] = {
									Sender = v.Sender,
									SenderId = v.SenderId,
									Message = v.Message,
									Time = v.Time
								}

								local already = false
								for _, t in ipairs(activeIncomingList) do
									if t == other then already = true break end
								end
								if not already then
									table.insert(activeIncomingList, other)
								end

								if not isInPrivateMode then
									if _G.SetChatPillDot then _G.SetChatPillDot(true) end
								end
								renderIncomingCards()
								renderMessages()
							end
						end
					end
				end
			end
		end)
	end

	if isInPrivateMode and currentPrivateTarget then
		enterPrivateMode(currentPrivateTarget, currentPrivateTargetId)
	end

	fetchChat()
	task.spawn(function()
		while alive and chatContainer and chatContainer.Parent do
			fetchChat()
			task.wait(3)
		end
	end)
end

-- ============================================================
-- SIDEBAR BUTTON
-- ============================================================
local function createSidebarButton(text, order, iconId, onClick)
	local btn = Instance.new("TextButton")
	btn.Name = text
	btn.Size = UDim2.new(1, 0, 0, 26)
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.LayoutOrder = order
	btn.Parent = SidebarButtonContainer

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 5)
	btnCorner.Parent = btn

	if iconId and iconId ~= "" then
		local btnIcon = Instance.new("ImageLabel")
		btnIcon.Name = "Icon"
		btnIcon.Size = UDim2.new(0, 14, 0, 14)
		btnIcon.Position = UDim2.new(0, 6, 0.5, -7)
		btnIcon.BackgroundTransparency = 1
		btnIcon.Image = "rbxassetid://" .. iconId
		btnIcon.ScaleType = Enum.ScaleType.Fit
		btnIcon.Parent = btn
	end

	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Label"
	textLabel.Size = UDim2.new(1, iconId and -24 or -16, 1, 0)
	textLabel.Position = UDim2.new(0, iconId and 24 or 8, 0, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextColor3 = Colors.SubText
	textLabel.Font = Enum.Font.GothamMedium
	textLabel.TextSize = 12
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.Parent = btn

	btn.MouseEnter:Connect(function()
		if activeTab ~= btn then
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.7, BackgroundColor3 = Colors.SlotHover }):Play()
			TweenService:Create(textLabel, TweenInfo.new(0.15), { TextColor3 = Colors.Text }):Play()
		end
	end)

	btn.MouseLeave:Connect(function()
		if activeTab ~= btn then
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(textLabel, TweenInfo.new(0.15), { TextColor3 = Colors.SubText }):Play()
		end
	end)

	btn.MouseButton1Click:Connect(function()
		for _, b in pairs(sidebarButtons) do
			TweenService:Create(b, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
			local lbl = b:FindFirstChild("Label")
			if lbl then TweenService:Create(lbl, TweenInfo.new(0.15), { TextColor3 = Colors.SubText }):Play() end
		end
		activeTab = btn
		TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.5, BackgroundColor3 = Colors.SlotHover }):Play()
		TweenService:Create(textLabel, TweenInfo.new(0.15), { TextColor3 = Colors.Text }):Play()

		if text == "Live Chat" then
			if execPill then execPill.Visible = false end
			if chatPill then chatPill.Visible = true end
		else
			if execPill then execPill.Visible = true end
			if chatPill then chatPill.Visible = false end
			if PanelRegistry.ChatCloseFn then PanelRegistry.ChatCloseFn() end
		end
		if onClick then onClick() end
	end)

	table.insert(sidebarButtons, btn)
	return btn
end

-- FIX: RBXScriptSignal tidak punya :Fire(); pill cukup toggle panel
-- (pill ini hanya tampil saat tab Live Chat aktif)
chatPill.MouseButton1Click:Connect(function()
	_G.ToggleChatPanelFromPill()
end)

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local query = SearchBox.Text:lower()
	for _, btn in pairs(SidebarButtonContainer:GetChildren()) do
		if btn:IsA("TextButton") then
			local label = btn:FindFirstChild("Label")
			if label then
				btn.Visible = (query == "" or label.Text:lower():find(query, 1, true) ~= nil)
			end
		end
	end
end)

local function applyPillTheme(themeName)
	ActiveTheme = themeName
	RainbowActive = (themeName == "Rainbow")
	if RainbowActive then return end

	local theme = ThemeColors[themeName]
	if not theme then return end

	for _, pill in pairs(allPills) do
		TweenService:Create(pill, TweenInfo.new(0.2), { BackgroundColor3 = theme.bg }):Play()
	end
	for _, stroke in pairs(allPillStrokes) do
		TweenService:Create(stroke, TweenInfo.new(0.2), { Color = theme.stroke }):Play()
	end
	for _, txt in pairs(allPillTexts) do
		TweenService:Create(txt, TweenInfo.new(0.2), { TextColor3 = theme.text }):Play()
	end
	TweenService:Create(DiscordLink, TweenInfo.new(0.2), { TextColor3 = theme.text }):Play()

	for _, border in pairs(allBorders) do
		if border and border.Parent then
			TweenService:Create(border, TweenInfo.new(0.2), { Color = theme.border }):Play()
		end
	end
	TopDivider.BackgroundColor3 = theme.border
	SidebarDivider.BackgroundColor3 = theme.border

	for _, border in pairs(infoLogoBorders) do
		if border and border.Parent then
			TweenService:Create(border, TweenInfo.new(0.2), { Color = theme.infoLogo or theme.border }):Play()
		end
	end
end

rainbowConnection = RunService.Heartbeat:Connect(function()
	if not RainbowActive then return end

	RainbowHue = (RainbowHue + 0.005) % 1
	local rainbowColor = Color3.fromHSV(RainbowHue, 0.8, 1)
	local rainbowDark = Color3.fromHSV(RainbowHue, 0.8, 0.4)
	local rainbowText = Color3.fromHSV(RainbowHue, 0.3, 1)

	for _, pill in pairs(allPills) do pill.BackgroundColor3 = rainbowDark end
	for _, stroke in pairs(allPillStrokes) do stroke.Color = rainbowColor end
	for _, txt in pairs(allPillTexts) do txt.TextColor3 = rainbowText end
	DiscordLink.TextColor3 = rainbowText

	for _, border in pairs(allBorders) do if border and border.Parent then border.Color = rainbowColor end end
	for _, border in pairs(infoLogoBorders) do if border and border.Parent then border.Color = rainbowColor end end
	TopDivider.BackgroundColor3 = rainbowColor
	SidebarDivider.BackgroundColor3 = rainbowColor
end)

-- ============================================================
-- PANEL ABOUT
-- ============================================================
local function loadAboutPanel()
	clearContent()

	local welcomeCard = Instance.new("Frame")
	welcomeCard.Name = "WelcomeCard"
	welcomeCard.Size = UDim2.new(1, 0, 0, 75)
	welcomeCard.Position = UDim2.new(0, 0, 0, 0)
	welcomeCard.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	welcomeCard.BorderSizePixel = 0
	welcomeCard.LayoutOrder = 1
	welcomeCard.Parent = Scroll

	local wCorner = Instance.new("UICorner")
	wCorner.CornerRadius = UDim.new(0, 8)
	wCorner.Parent = welcomeCard

	local wStroke = Instance.new("UIStroke")
	wStroke.Color = ThemeColors[ActiveTheme].border
	wStroke.Thickness = 1
	wStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	wStroke.Parent = welcomeCard
	registerBorder(wStroke)

	local wTitle = Instance.new("TextLabel")
	wTitle.Size = UDim2.new(1, -30, 0, 20)
	wTitle.Position = UDim2.new(0, 14, 0, 8)
	wTitle.BackgroundTransparency = 1
	wTitle.Text = "Welcome to Zorx"
	wTitle.TextColor3 = Colors.Text
	wTitle.Font = Enum.Font.GothamBold
	wTitle.TextSize = 13
	wTitle.TextXAlignment = Enum.TextXAlignment.Left
	wTitle.Parent = welcomeCard

	local wDesc = Instance.new("TextLabel")
	wDesc.Size = UDim2.new(1, -28, 0, 38)
	wDesc.Position = UDim2.new(0, 14, 0, 30)
	wDesc.BackgroundTransparency = 1
	wDesc.Text = "Welcome! This hub is designed to keep every feature organized, responsive, and easy to use. Select a tab from the sidebar to get started."
	wDesc.TextColor3 = Color3.fromRGB(170, 170, 190)
	wDesc.Font = Enum.Font.Gotham
	wDesc.TextSize = 9.5
	wDesc.TextXAlignment = Enum.TextXAlignment.Left
	wDesc.TextYAlignment = Enum.TextYAlignment.Top
	wDesc.TextWrapped = true
	wDesc.Parent = welcomeCard

	local imageCard = Instance.new("Frame")
	imageCard.Name = "ImageCard"
	imageCard.Size = UDim2.new(1, 0, 0, 140)
	imageCard.Position = UDim2.new(0, 0, 0, 0)
	imageCard.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	imageCard.BorderSizePixel = 0
	imageCard.ClipsDescendants = true
	imageCard.LayoutOrder = 2
	imageCard.Parent = Scroll

	local iCorner = Instance.new("UICorner")
	iCorner.CornerRadius = UDim.new(0, 8)
	iCorner.Parent = imageCard

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -4, 1, -4)
	img.Position = UDim2.new(0.5, 0, 0.5, 0)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Image = "rbxassetid://91006115016356"
	img.ScaleType = Enum.ScaleType.Stretch
	img.ClipsDescendants = true
	img.Parent = imageCard

	local imgCorner = Instance.new("UICorner")
	imgCorner.CornerRadius = UDim.new(0, 7)
	imgCorner.Parent = img

	local iStroke = Instance.new("UIStroke")
	iStroke.Color = ThemeColors[ActiveTheme].border
	iStroke.Thickness = 1
	iStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	iStroke.Parent = imageCard
	registerBorder(iStroke)
end

-- ============================================================
-- PANEL INFO
-- ============================================================
local function loadInfoPanel()
	clearContent()

	local communityCard = Instance.new("Frame")
	communityCard.Name = "CommunityCard"
	communityCard.Size = UDim2.new(1, 0, 0, 145)
	communityCard.Position = UDim2.new(0, 0, 0, 0)
	communityCard.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	communityCard.BorderSizePixel = 0
	communityCard.LayoutOrder = 1
	communityCard.Parent = Scroll

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 8)
	cCorner.Parent = communityCard

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = ThemeColors[ActiveTheme].border
	cStroke.Thickness = 1
	cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cStroke.Parent = communityCard
	registerBorder(cStroke)

	local logoBox = Instance.new("Frame")
	logoBox.Size = UDim2.new(0, 54, 0, 54)
	logoBox.Position = UDim2.new(0, 14, 0, 14)
	logoBox.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	logoBox.BorderSizePixel = 0
	logoBox.ClipsDescendants = true
	logoBox.Parent = communityCard

	local logoCorner = Instance.new("UICorner")
	logoCorner.CornerRadius = UDim.new(0, 7)
	logoCorner.Parent = logoBox

	local logoStroke = Instance.new("UIStroke")
	logoStroke.Color = ThemeColors[ActiveTheme].infoLogo or ThemeColors[ActiveTheme].border
	logoStroke.Thickness = 1
	logoStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	logoStroke.Parent = logoBox
	registerInfoLogoBorder(logoStroke)

	local logoImg2 = Instance.new("ImageLabel")
	logoImg2.Size = UDim2.new(1, -4, 1, -4)
	logoImg2.Position = UDim2.new(0.5, 0, 0.5, 0)
	logoImg2.AnchorPoint = Vector2.new(0.5, 0.5)
	logoImg2.BackgroundTransparency = 1
	logoImg2.BorderSizePixel = 0
	logoImg2.Image = "rbxassetid://77776661633653"
	logoImg2.ScaleType = Enum.ScaleType.Fit
	logoImg2.ClipsDescendants = true
	logoImg2.Parent = logoBox

	local logoImgCorner = Instance.new("UICorner")
	logoImgCorner.CornerRadius = UDim.new(0, 6)
	logoImgCorner.Parent = logoImg2

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, -85, 0, 18)
	cTitle.Position = UDim2.new(0, 80, 0, 16)
	cTitle.BackgroundTransparency = 1
	cTitle.Text = "Zorx Community"
	cTitle.TextColor3 = Colors.Text
	cTitle.Font = Enum.Font.GothamBold
	cTitle.TextSize = 12
	cTitle.TextXAlignment = Enum.TextXAlignment.Left
	cTitle.Parent = communityCard

	local cInfo = Instance.new("TextLabel")
	cInfo.Size = UDim2.new(1, -85, 0, 30)
	cInfo.Position = UDim2.new(0, 80, 0, 36)
	cInfo.BackgroundTransparency = 1
	cInfo.Text = "- Version: Loading...\n- Last Update: Loading..."
	cInfo.TextColor3 = Color3.fromRGB(170, 170, 190)
	cInfo.Font = Enum.Font.Gotham
	cInfo.TextSize = 10
	cInfo.TextXAlignment = Enum.TextXAlignment.Left
	cInfo.TextYAlignment = Enum.TextYAlignment.Top
	cInfo.Parent = communityCard

	local function fetchLiveInfo()
		task.spawn(function()
			if reqFunc then
				pcall(function()
					local response = reqFunc({
						Url = DB .. "/info.json",
						Method = "GET"
					})
					if response and (response.StatusCode == 200 or response.Status == 200) then
						local data = HttpService:JSONDecode(response.Body)
						if type(data) == "table" and cInfo and cInfo.Parent then
							local ver = data.Version or "v1.0"
							local updateDate = data.LastUpdate or getTodayDate()
							cInfo.Text = "- Version: " .. ver .. "\n- Last Update: " .. updateDate
						end
					end
				end)
			end
		end)
	end

	fetchLiveInfo()

	local copyDiscordBtn = Instance.new("TextButton")
	copyDiscordBtn.Size = UDim2.new(0.5, -18, 0, 32)
	copyDiscordBtn.Position = UDim2.new(0, 14, 0, 96)
	copyDiscordBtn.BackgroundColor3 = Color3.fromRGB(30, 38, 32)
	copyDiscordBtn.BorderSizePixel = 0
	copyDiscordBtn.Text = ""
	copyDiscordBtn.AutoButtonColor = false
	copyDiscordBtn.Parent = communityCard

	local cdCorner = Instance.new("UICorner")
	cdCorner.CornerRadius = UDim.new(0, 6)
	cdCorner.Parent = copyDiscordBtn

	local cdStroke = Instance.new("UIStroke")
	cdStroke.Color = ThemeColors[ActiveTheme].border
	cdStroke.Thickness = 1
	cdStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cdStroke.Parent = copyDiscordBtn
	registerBorder(cdStroke)

	local cdText = Instance.new("TextLabel")
	cdText.Size = UDim2.new(1, -45, 1, 0)
	cdText.Position = UDim2.new(0, 12, 0, 0)
	cdText.BackgroundTransparency = 1
	cdText.Text = "Copy Discord Invite"
	cdText.TextColor3 = Color3.fromRGB(230, 240, 235)
	cdText.Font = Enum.Font.GothamBold
	cdText.TextSize = 10
	cdText.TextXAlignment = Enum.TextXAlignment.Left
	cdText.Parent = copyDiscordBtn

	local cdIcon = Instance.new("ImageLabel")
	cdIcon.Size = UDim2.new(0, 14, 0, 14)
	cdIcon.Position = UDim2.new(1, -22, 0.5, -7)
	cdIcon.BackgroundTransparency = 1
	cdIcon.Image = "rbxassetid://101397742551590"
	cdIcon.ScaleType = Enum.ScaleType.Fit
	cdIcon.Parent = copyDiscordBtn

	local updateBtn = Instance.new("TextButton")
	updateBtn.Size = UDim2.new(0.5, -18, 0, 32)
	updateBtn.Position = UDim2.new(0.5, 4, 0, 96)
	updateBtn.BackgroundColor3 = Color3.fromRGB(30, 38, 32)
	updateBtn.BorderSizePixel = 0
	updateBtn.Text = ""
	updateBtn.AutoButtonColor = false
	updateBtn.Parent = communityCard

	local udCorner = Instance.new("UICorner")
	udCorner.CornerRadius = UDim.new(0, 6)
	udCorner.Parent = updateBtn

	local udStroke = Instance.new("UIStroke")
	udStroke.Color = ThemeColors[ActiveTheme].border
	udStroke.Thickness = 1
	udStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	udStroke.Parent = updateBtn
	registerBorder(udStroke)

	local udText = Instance.new("TextLabel")
	udText.Size = UDim2.new(1, -45, 1, 0)
	udText.Position = UDim2.new(0, 12, 0, 0)
	udText.BackgroundTransparency = 1
	udText.Text = "Refresh Info"
	udText.TextColor3 = Color3.fromRGB(230, 240, 235)
	udText.Font = Enum.Font.GothamBold
	udText.TextSize = 10
	udText.TextXAlignment = Enum.TextXAlignment.Left
	udText.Parent = updateBtn

	local udIcon = Instance.new("ImageLabel")
	udIcon.Size = UDim2.new(0, 14, 0, 14)
	udIcon.Position = UDim2.new(1, -22, 0.5, -7)
	udIcon.BackgroundTransparency = 1
	udIcon.Image = "rbxassetid://137170375224448"
	udIcon.ScaleType = Enum.ScaleType.Fit
	udIcon.Parent = updateBtn

	copyDiscordBtn.MouseButton1Click:Connect(function()
		pcall(function()
			if setclipboard then setclipboard("https://discord.gg/3MrpqYycs")
			elseif toclipboard then toclipboard("https://discord.gg/3MrpqYycs") end
		end)
		createTopRightNotification("Discord Invite", "Successfully copied to your clipboard!", "82414580295798", 4)
	end)

	updateBtn.MouseButton1Click:Connect(function()
		local rotateInfo = TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)
		TweenService:Create(udIcon, rotateInfo, {Rotation = 360}):Play()
		fetchLiveInfo()
		task.wait(0.8)
		if udIcon and udIcon.Parent then udIcon.Rotation = 0 end
		createTopRightNotification("Info Updated", "Latest version and date successfully fetched!", "82414580295798", 4)
	end)
end

-- ============================================================
-- PANEL SETTINGS
-- ============================================================
local function loadSetingsPanel()
	clearContent()

	local header = Instance.new("TextLabel")
	header.Name = "Header_Colours"
	header.Size = UDim2.new(1, 0, 0, 16)
	header.BackgroundTransparency = 1
	header.Text = "COLOURS"
	header.TextColor3 = Colors.SubText
	header.Font = Enum.Font.GothamBold
	header.TextSize = 10
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.LayoutOrder = 1
	header.Parent = Scroll

	local dropdownRow = Instance.new("Frame")
	dropdownRow.Name = "Dropdown_Colours"
	dropdownRow.Size = UDim2.new(1, 0, 0, 42)
	dropdownRow.BackgroundColor3 = Colors.Slot
	dropdownRow.BorderSizePixel = 0
	dropdownRow.LayoutOrder = 2
	dropdownRow.Parent = Scroll

	local drCorner = Instance.new("UICorner")
	drCorner.CornerRadius = UDim.new(0, 6)
	drCorner.Parent = dropdownRow

	local drStroke = Instance.new("UIStroke")
	drStroke.Color = ThemeColors[ActiveTheme].border
	drStroke.Thickness = 1
	drStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	drStroke.Parent = dropdownRow
	registerBorder(drStroke)

	local drTitle = Instance.new("TextLabel")
	drTitle.Size = UDim2.new(1, -130, 0, 16)
	drTitle.Position = UDim2.new(0, 10, 0, 6)
	drTitle.BackgroundTransparency = 1
	drTitle.Text = "Warna UI"
	drTitle.TextColor3 = Colors.Text
	drTitle.Font = Enum.Font.GothamMedium
	drTitle.TextSize = 11
	drTitle.TextXAlignment = Enum.TextXAlignment.Left
	drTitle.Parent = dropdownRow

	local drDesc = Instance.new("TextLabel")
	drDesc.Size = UDim2.new(1, -130, 0, 12)
	drDesc.Position = UDim2.new(0, 10, 0, 22)
	drDesc.BackgroundTransparency = 1
	drDesc.Text = "Ganti warna pill + border"
	drDesc.TextColor3 = Colors.SubText
	drDesc.Font = Enum.Font.Gotham
	drDesc.TextSize = 9
	drDesc.TextXAlignment = Enum.TextXAlignment.Left
	drDesc.Parent = dropdownRow

	local dropBox = Instance.new("TextButton")
	dropBox.Size = UDim2.new(0, 110, 0, 24)
	dropBox.Position = UDim2.new(1, -120, 0.5, -12)
	dropBox.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
	dropBox.BorderSizePixel = 0
	dropBox.Text = ActiveTheme
	dropBox.TextColor3 = Colors.Text
	dropBox.Font = Enum.Font.Gotham
	dropBox.TextSize = 10
	dropBox.AutoButtonColor = false
	dropBox.Parent = dropdownRow

	local dbCorner = Instance.new("UICorner")
	dbCorner.CornerRadius = UDim.new(0, 5)
	dbCorner.Parent = dropBox

	local popup = Instance.new("Frame")
	popup.Name = "Popup_Colours"
	popup.Size = UDim2.new(0, 110, 0, 0)
	popup.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	popup.BorderSizePixel = 0
	popup.Visible = false
	popup.ZIndex = 100
	popup.ClipsDescendants = true
	popup.Parent = PopupLayer

	local popupCorner = Instance.new("UICorner")
	popupCorner.CornerRadius = UDim.new(0, 5)
	popupCorner.Parent = popup

	local popupStroke = Instance.new("UIStroke")
	popupStroke.Color = Colors.Stroke
	popupStroke.Thickness = 1
	popupStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	popupStroke.Parent = popup

	local popupScroll = Instance.new("ScrollingFrame")
	popupScroll.Size = UDim2.new(1, 0, 1, 0)
	popupScroll.BackgroundTransparency = 1
	popupScroll.BorderSizePixel = 0
	popupScroll.ScrollBarThickness = 3
	popupScroll.ScrollBarImageColor3 = Colors.Stroke
	popupScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	popupScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	popupScroll.ZIndex = 101
	popupScroll.Parent = popup

	local popupList = Instance.new("UIListLayout")
	popupList.SortOrder = Enum.SortOrder.LayoutOrder
	popupList.Padding = UDim.new(0, 2)
	popupList.Parent = popupScroll

	local popupPad = Instance.new("UIPadding")
	popupPad.PaddingTop = UDim.new(0, 4)
	popupPad.PaddingBottom = UDim.new(0, 4)
	popupPad.PaddingLeft = UDim.new(0, 4)
	popupPad.PaddingRight = UDim.new(0, 4)
	popupPad.Parent = popupScroll

	local isOpen = false

	local themeList = {
		"None", "Rainbow", "Biru", "Ungu", "Hijau", "Kuning", "Oren",
		"Merah", "Pink", "Cyan", "Putih", "Hitam", "Emas",
		"Abu", "Lime", "Marun", "Navy"
	}

	local function refreshPopup()
		for _, child in pairs(popupScroll:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end

		local count = 0
		for _, themeName in ipairs(themeList) do
			count += 1
			local themeData = ThemeColors[themeName]
			local dotColor
			if themeName == "Rainbow" then
				dotColor = Color3.fromHSV(tick() % 1, 0.8, 1)
			elseif themeName == "None" then
				dotColor = NoneDotColor
			else
				dotColor = themeData and themeData.stroke or DefaultPillStroke
			end

			local item = Instance.new("TextButton")
			item.Size = UDim2.new(1, -6, 0, 24)
			item.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
			item.BackgroundTransparency = 1
			item.BorderSizePixel = 0
			item.Text = ""
			item.AutoButtonColor = false
			item.LayoutOrder = count
			item.ZIndex = 102
			item.Parent = popupScroll

			local itemCorner = Instance.new("UICorner")
			itemCorner.CornerRadius = UDim.new(0, 4)
			itemCorner.Parent = item

			local dot = Instance.new("Frame")
			dot.Size = UDim2.new(0, 12, 0, 12)
			dot.Position = UDim2.new(0, 6, 0.5, -6)
			dot.BackgroundColor3 = dotColor
			dot.BorderSizePixel = 0
			dot.ZIndex = 103
			dot.Parent = item

			local dotCorner = Instance.new("UICorner")
			dotCorner.CornerRadius = UDim.new(1, 0)
			dotCorner.Parent = dot

			local dotStroke = Instance.new("UIStroke")
			dotStroke.Color = Color3.fromRGB(80, 80, 90)
			dotStroke.Thickness = 1
			dotStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			dotStroke.Parent = dot

			local itemText = Instance.new("TextLabel")
			itemText.Size = UDim2.new(1, -30, 1, 0)
			itemText.Position = UDim2.new(0, 24, 0, 0)
			itemText.BackgroundTransparency = 1
			itemText.Text = themeName
			itemText.TextColor3 = Colors.Text
			itemText.Font = Enum.Font.Gotham
			itemText.TextSize = 10
			itemText.TextXAlignment = Enum.TextXAlignment.Left
			itemText.ZIndex = 103
			itemText.Parent = item

			if ActiveTheme == themeName then
				item.BackgroundTransparency = 0.5
				item.BackgroundColor3 = Colors.SlotHover
			end

			item.MouseEnter:Connect(function()
				item.BackgroundTransparency = 0.5
				item.BackgroundColor3 = Colors.SlotHover
			end)

			item.MouseLeave:Connect(function()
				if ActiveTheme ~= themeName then
					item.BackgroundTransparency = 1
				end
			end)

			item.MouseButton1Click:Connect(function()
				applyPillTheme(themeName)
				dropBox.Text = themeName
				isOpen = false
				popup.Visible = false
				popup.Size = UDim2.new(0, 110, 0, 0)
			end)
		end

		return count
	end

	dropBox.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then
			local count = refreshPopup()
			-- FIX: hitung posisi relatif terhadap PopupLayer (bukan layar)
			local absPos = dropBox.AbsolutePosition
			local absSize = dropBox.AbsoluteSize
			local layerPos = PopupLayer.AbsolutePosition
			popup.Position = UDim2.new(0, absPos.X - layerPos.X - 3, 0, absPos.Y - layerPos.Y + absSize.Y + 2)
			popup.Visible = true
			local h = math.max(math.min(count, 8) * 26 + 8, 30)
			popup.Size = UDim2.new(0, 110, 0, h)
		else
			popup.Visible = false
			popup.Size = UDim2.new(0, 110, 0, 0)
		end
	end)
end

-- ============================================================
-- FARM FILTER CARDS (UI INTEGRATION)
-- Filter UI only: no remote firing / zone bypass automation.
-- ============================================================
local FARM_RARITY_ORDER = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "God", "Divine", "Cosmic", "Exclusive"}
local FARM_PET_CATALOG = {
    Common={"Cow","Chick","Horse","Bunny","Sheep","Pig","Scarecrow"},
    Uncommon={"Bear","Fox","MushroomMan","Owl"},
    Rare={"Zebra","Meerkat","Rhino","Giraffe"},
    Epic={"Monkey","Tapir","Sloth","TikiMan","Gorilla","MummyCroc","Vulture","Cobra","Mummy","Fennec"},
    Legendary={"Walrus","Sabertooth","GlacierBear","Snowman","PolarBear","Mammoth","Troll","Anaconda","Crocodile","BoneCentipede"},
    Mythic={"Whale","SeaSerpent","Dolphin","GhostPirate","Orca","CoralWhale","Pufferfish","Kraken","Anglerfish","SeaKing","Shark","VoidAngler"},
    Secret={"BoneChief","Raptor","Triceratops","ClownLion","JackInTheBox","StrongmanGorilla","BoxerKangaroo","JesterMonkey"},
    God={"SkeletonKing","Werewolf","SkeletonHorse","HeadlessHorseman","SpiderQueen","BoneDragon"},
    Divine={"LavaTitan","VolcanoTurtle","LavaBull","DemonBull","FireDemon","Hellhound"},
    Cosmic={"MountainRam","PaperTiger","Samurai","UfoCow","MechaGorilla","MechaRex","SawMantis","RocketRhino","ClockworkOwl","DrillMole"},
    Exclusive={"Dragon","Unicorn","WarBoar","Fenrir","Centaur","Hydra","Cerberus","Griffin","AlienHound","NebulaRay","FloatBeast","HammerRaptor","SixArmApe"}
}
local farmSelectedRarities, farmSelectedPets = {}, {}
local farmAutoSnipeEnabled = false
local function farmCount(t) local n=0; for _ in pairs(t) do n+=1 end; return n end

local function loadFarmPanel()
    clearContent()
    local order = 0
    local function makeCard(titleText, descText, height)
        order += 1
        local card = Instance.new("Frame")
        card.Name = titleText:gsub("%W", "") .. "Card"
        card.Size = UDim2.new(1, -2, 0, height)
        card.BackgroundColor3 = Colors.Slot
        card.BorderSizePixel = 0
        card.LayoutOrder = order
        card.Parent = Scroll
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)
        local stroke = Instance.new("UIStroke", card)
        stroke.Color = ThemeColors[ActiveTheme].border
        stroke.Thickness = 1
        registerBorder(stroke)
        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, -66, 0, 18)
        title.Position = UDim2.new(0, 10, 0, 7)
        title.BackgroundTransparency = 1
        title.Text = titleText
        title.TextColor3 = Colors.Text
        title.Font = Enum.Font.GothamBold
        title.TextSize = 11
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Parent = card
        local desc = Instance.new("TextLabel")
        desc.Size = UDim2.new(1, -20, 0, 13)
        desc.Position = UDim2.new(0, 10, 0, 25)
        desc.BackgroundTransparency = 1
        desc.Text = descText
        desc.TextColor3 = Colors.SubText
        desc.Font = Enum.Font.Gotham
        desc.TextSize = 9
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.Parent = card
        local close = Instance.new("TextButton")
        close.Size = UDim2.new(0, 24, 0, 22)
        close.Position = UDim2.new(1, -31, 0, 6)
        close.BackgroundColor3 = Colors.Panel
        close.BorderSizePixel = 0
        close.Text = "×"
        close.TextColor3 = Colors.Text
        close.Font = Enum.Font.GothamBold
        close.TextSize = 15
        close.AutoButtonColor = false
        close.Parent = card
        Instance.new("UICorner", close).CornerRadius = UDim.new(0, 5)
        local reopen = Instance.new("TextButton")
        reopen.Size = UDim2.new(1, -2, 0, 30)
        reopen.BackgroundColor3 = Colors.Slot
        reopen.BorderSizePixel = 0
        reopen.Text = "Buka " .. titleText
        reopen.TextColor3 = Colors.Text
        reopen.Font = Enum.Font.GothamMedium
        reopen.TextSize = 10
        reopen.Visible = false
        reopen.LayoutOrder = order
        reopen.Parent = Scroll
        Instance.new("UICorner", reopen).CornerRadius = UDim.new(0, 6)
        local rs = Instance.new("UIStroke", reopen)
        rs.Color = ThemeColors[ActiveTheme].border
        rs.Thickness = 1
        registerBorder(rs)
        close.MouseButton1Click:Connect(function() card.Visible=false; reopen.Visible=true end)
        reopen.MouseButton1Click:Connect(function() card.Visible=true; reopen.Visible=false end)
        return card
    end

    local rarityCard = makeCard("PILIH RARITY", "Tekan untuk memilih satu atau beberapa rarity", 205)
    local rarityArea = Instance.new("Frame")
    rarityArea.Size = UDim2.new(1, -16, 1, -52)
    rarityArea.Position = UDim2.new(0, 8, 0, 46)
    rarityArea.BackgroundTransparency = 1
    rarityArea.Parent = rarityCard
    local rarityGrid = Instance.new("UIGridLayout")
    rarityGrid.CellSize = UDim2.new(0.5, -4, 0, 25)
    rarityGrid.CellPadding = UDim2.new(0, 6, 0, 5)
    rarityGrid.SortOrder = Enum.SortOrder.LayoutOrder
    rarityGrid.Parent = rarityArea
    local petCard = makeCard("PILIH PET", "Daftar pet mengikuti rarity yang dipilih", 250)
    local petArea = Instance.new("ScrollingFrame")
    petArea.Size = UDim2.new(1, -16, 1, -52)
    petArea.Position = UDim2.new(0, 8, 0, 46)
    petArea.BackgroundColor3 = Colors.Panel
    petArea.BorderSizePixel = 0
    petArea.ScrollBarThickness = 3
    petArea.ScrollBarImageColor3 = Colors.Stroke
    petArea.AutomaticCanvasSize = Enum.AutomaticSize.Y
    petArea.CanvasSize = UDim2.new(0,0,0,0)
    petArea.Parent = petCard
    Instance.new("UICorner", petArea).CornerRadius = UDim.new(0, 5)
    local petListLayout = Instance.new("UIListLayout")
    petListLayout.Padding = UDim.new(0, 4)
    petListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    petListLayout.Parent = petArea
    local petPad = Instance.new("UIPadding", petArea)
    petPad.PaddingTop=UDim.new(0,5); petPad.PaddingBottom=UDim.new(0,5)
    petPad.PaddingLeft=UDim.new(0,5); petPad.PaddingRight=UDim.new(0,5)

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 18)
    status.Position = UDim2.new(0, 8, 1, -22)
    status.BackgroundTransparency = 1
    status.Text = "Rarity: 0 | Pet: 0"
    status.TextColor3 = Colors.SubText
    status.Font = Enum.Font.Gotham
    status.TextSize = 9
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = petCard

    local function updateStatus()
        status.Text = "Rarity: "..farmCount(farmSelectedRarities).." | Pet: "..farmCount(farmSelectedPets)
    end
    local function refreshPets()
        for _, child in ipairs(petArea:GetChildren()) do
            if child ~= petListLayout and child ~= petPad then child:Destroy() end
        end
        local names = {}
        for rarity in pairs(farmSelectedRarities) do
            for _, name in ipairs(FARM_PET_CATALOG[rarity] or {}) do names[name]=true end
        end
        local sorted={}; for name in pairs(names) do table.insert(sorted,name) end; table.sort(sorted)
        for i,name in ipairs(sorted) do
            local btn=Instance.new("TextButton")
            btn.Size=UDim2.new(1,-2,0,25); btn.LayoutOrder=i
            btn.BackgroundColor3=farmSelectedPets[name] and Colors.SlotHover or Colors.Slot
            btn.BorderSizePixel=0; btn.Text=(farmSelectedPets[name] and "✓  " or "＋  ")..name
            btn.TextColor3=farmSelectedPets[name] and Colors.Text or Colors.SubText
            btn.Font=Enum.Font.GothamMedium; btn.TextSize=10; btn.TextXAlignment=Enum.TextXAlignment.Left
            btn.AutoButtonColor=false; btn.Parent=petArea
            Instance.new("UICorner",btn).CornerRadius=UDim.new(0,4)
            local st=Instance.new("UIStroke",btn); st.Color=farmSelectedPets[name] and ThemeColors[ActiveTheme].border or Colors.Stroke; st.Thickness=1
            btn.MouseButton1Click:Connect(function()
                farmSelectedPets[name]=not farmSelectedPets[name] and true or nil
                refreshPets(); updateStatus()
            end)
        end
        if #sorted==0 then
            local empty=Instance.new("TextLabel")
            empty.Size=UDim2.new(1,-4,0,28); empty.BackgroundTransparency=1
            empty.Text="Pilih rarity terlebih dahulu"; empty.TextColor3=Colors.SubText
            empty.Font=Enum.Font.Gotham; empty.TextSize=10; empty.Parent=petArea
        end
        updateStatus()
    end
    for i,rarity in ipairs(FARM_RARITY_ORDER) do
        local btn=Instance.new("TextButton")
        btn.LayoutOrder=i; btn.BackgroundColor3=farmSelectedRarities[rarity] and Colors.SlotHover or Colors.Panel
        btn.BorderSizePixel=0; btn.Text=(farmSelectedRarities[rarity] and "✓  " or "＋  ")..rarity
        btn.TextColor3=Colors.Text; btn.Font=Enum.Font.GothamMedium; btn.TextSize=10
        btn.AutoButtonColor=false; btn.Parent=rarityArea
        Instance.new("UICorner",btn).CornerRadius=UDim.new(0,4)
        local st=Instance.new("UIStroke",btn); st.Color=farmSelectedRarities[rarity] and ThemeColors[ActiveTheme].border or Colors.Stroke; st.Thickness=1
        btn.MouseButton1Click:Connect(function()
            farmSelectedRarities[rarity]=not farmSelectedRarities[rarity] and true or nil
            btn.BackgroundColor3=farmSelectedRarities[rarity] and Colors.SlotHover or Colors.Panel
            st.Color=farmSelectedRarities[rarity] and ThemeColors[ActiveTheme].border or Colors.Stroke
            refreshPets()
        end)
    end
    refreshPets()

    local autoCard = makeCard("AUTO SNIPE", "Sakelar tampilan status auto snipe", 72)
    local toggle = Instance.new("TextButton")
    toggle.Size=UDim2.new(0,78,0,27); toggle.Position=UDim2.new(1,-88,0,36)
    toggle.BackgroundColor3=Colors.Panel; toggle.BorderSizePixel=0
    toggle.Text="OFF"; toggle.TextColor3=Colors.SubText
    toggle.Font=Enum.Font.GothamBold; toggle.TextSize=10; toggle.AutoButtonColor=false; toggle.Parent=autoCard
    Instance.new("UICorner",toggle).CornerRadius=UDim.new(0,5)
    local toggleStroke=Instance.new("UIStroke",toggle); toggleStroke.Color=Colors.Stroke; toggleStroke.Thickness=1
    local autoDesc=Instance.new("TextLabel")
    autoDesc.Size=UDim2.new(1,-104,0,26); autoDesc.Position=UDim2.new(0,10,0,38)
    autoDesc.BackgroundTransparency=1; autoDesc.Text="Status: nonaktif"; autoDesc.TextColor3=Colors.SubText
    autoDesc.Font=Enum.Font.Gotham; autoDesc.TextSize=9; autoDesc.TextXAlignment=Enum.TextXAlignment.Left
    autoDesc.Parent=autoCard
    toggle.MouseButton1Click:Connect(function()
        farmAutoSnipeEnabled=not farmAutoSnipeEnabled
        toggle.Text=farmAutoSnipeEnabled and "ON" or "OFF"
        toggle.BackgroundColor3=farmAutoSnipeEnabled and Colors.SlotHover or Colors.Panel
        toggle.TextColor3=farmAutoSnipeEnabled and Colors.Text or Colors.SubText
        toggleStroke.Color=farmAutoSnipeEnabled and ThemeColors[ActiveTheme].border or Colors.Stroke
        autoDesc.Text=farmAutoSnipeEnabled and "Status: ON (UI saja)" or "Status: nonaktif"
    end)
end

local miscLockedText = "M\226\128\139i\226\128\139s\226\128\139c"

createSidebarButton("About", 1, "135090089738327", loadAboutPanel)
createSidebarButton("Farm", 2, "98852406765639", loadFarmPanel)
createSidebarButton(miscLockedText, 3, "112245774650566", function() end)

local sideDivider = Instance.new("Frame")
sideDivider.Size = UDim2.new(1, 0, 0, 1)
sideDivider.BackgroundColor3 = DefaultBorder
sideDivider.BorderSizePixel = 0
sideDivider.LayoutOrder = 4
sideDivider.Parent = SidebarButtonContainer

createSidebarButton("Live Chat", 5, "105588735802729", loadLiveChat)

local spacer = Instance.new("Frame")
spacer.Size = UDim2.new(1, 0, 0, 4)
spacer.BackgroundTransparency = 1
spacer.LayoutOrder = 6
spacer.Parent = SidebarButtonContainer

createSidebarButton("Setings", 7, "117852848591099", loadSetingsPanel)
createSidebarButton("Info", 8, "117372440865704", loadInfoPanel)

task.wait(0.1)

activeTab = sidebarButtons[1]
if sidebarButtons[1] then
	local lbl = sidebarButtons[1]:FindFirstChild("Label")
	if lbl then
		lbl.TextColor3 = Colors.Text
	end
	TweenService:Create(sidebarButtons[1], TweenInfo.new(0.15), {
		BackgroundTransparency = 0.5,
		BackgroundColor3 = Colors.SlotHover
	}):Play()
end

loadAboutPanel()

-- ============================================================
-- UI ANNOUNCEMENT
-- ============================================================
local AnnouncPanel = Instance.new("Frame")
AnnouncPanel.Name = "AnnouncPanel"
AnnouncPanel.Size = UDim2.new(0, 260, 0, 42)
AnnouncPanel.Position = UDim2.new(1, -270, 0, 38)
AnnouncPanel.BackgroundColor3 = Colors.Panel
AnnouncPanel.BorderSizePixel = 0
AnnouncPanel.Visible = false
AnnouncPanel.ZIndex = 50
AnnouncPanel.ClipsDescendants = false
AnnouncPanel.Parent = Main

PanelRegistry.AnnouncementPanel = AnnouncPanel

local apCorner = Instance.new("UICorner")
apCorner.CornerRadius = UDim.new(0, 8)
apCorner.Parent = AnnouncPanel

local apStroke = Instance.new("UIStroke")
apStroke.Color = DefaultBorder
apStroke.Thickness = 1
apStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
apStroke.Parent = AnnouncPanel
registerBorder(apStroke)

local apHeader = Instance.new("Frame")
apHeader.Name = "Header"
apHeader.Size = UDim2.new(1, 0, 0, 32)
apHeader.Position = UDim2.new(0, 0, 0, 0)
apHeader.BackgroundTransparency = 1
apHeader.ZIndex = 51
apHeader.Parent = AnnouncPanel

local apTitle = Instance.new("TextLabel")
apTitle.Size = UDim2.new(1, -30, 1, 0)
apTitle.Position = UDim2.new(0, 12, 0, 0)
apTitle.BackgroundTransparency = 1
apTitle.Text = "Announcements"
apTitle.TextColor3 = Colors.Text
apTitle.Font = Enum.Font.GothamBold
apTitle.TextSize = 12
apTitle.TextXAlignment = Enum.TextXAlignment.Left
apTitle.ZIndex = 52
apTitle.Parent = apHeader

local apCloseBtn = Instance.new("TextButton")
apCloseBtn.Size = UDim2.new(0, 20, 0, 20)
apCloseBtn.Position = UDim2.new(1, -25, 0.5, -10)
apCloseBtn.BackgroundTransparency = 1
apCloseBtn.Text = ""
apCloseBtn.AutoButtonColor = false
apCloseBtn.ZIndex = 52
apCloseBtn.Parent = apHeader

local apCloseIcon = Instance.new("ImageLabel")
apCloseIcon.Size = UDim2.new(0, 10, 0, 10)
apCloseIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
apCloseIcon.AnchorPoint = Vector2.new(0.5, 0.5)
apCloseIcon.BackgroundTransparency = 1
apCloseIcon.Image = "rbxassetid://85435035697164"
apCloseIcon.ImageColor3 = Color3.fromRGB(170, 170, 180)
apCloseIcon.ScaleType = Enum.ScaleType.Fit
apCloseIcon.ZIndex = 53
apCloseIcon.Parent = apCloseBtn

local apList = Instance.new("Frame")
apList.Name = "MsgContainer"
apList.Size = UDim2.new(1, -16, 0, 0)
apList.Position = UDim2.new(0, 8, 0, 34)
apList.BackgroundTransparency = 1
apList.AutomaticSize = Enum.AutomaticSize.Y
apList.ZIndex = 51
apList.Parent = AnnouncPanel

local apListLayout = Instance.new("UIListLayout")
apListLayout.SortOrder = Enum.SortOrder.LayoutOrder
apListLayout.Padding = UDim.new(0, 4)
apListLayout.Parent = apList

local apEmptyLabel = Instance.new("TextLabel")
apEmptyLabel.Name = "EmptyLabel"
apEmptyLabel.Size = UDim2.new(1, 0, 0, 20)
apEmptyLabel.BackgroundTransparency = 1
apEmptyLabel.Text = "No notifications yet"
apEmptyLabel.TextColor3 = Colors.SubText
apEmptyLabel.Font = Enum.Font.Gotham
apEmptyLabel.TextSize = 10
apEmptyLabel.TextXAlignment = Enum.TextXAlignment.Center
apEmptyLabel.TextYAlignment = Enum.TextYAlignment.Center
apEmptyLabel.LayoutOrder = 0
apEmptyLabel.Visible = true
apEmptyLabel.ZIndex = 52
apEmptyLabel.Parent = apList

local function countAnnouncements()
	local n = 0
	for _, c in pairs(apList:GetChildren()) do
		if c:IsA("Frame") and c.Name == "AnnMsg" then
			n += 1
		end
	end
	return n
end

local function refreshAnnouncPanelSize()
	local n = countAnnouncements()
	apEmptyLabel.Visible = (n == 0)

	task.defer(function()
		local targetH
		if n == 0 then
			targetH = 42 + 20
		else
			targetH = 34 + apList.AbsoluteSize.Y + 8
		end
		AnnouncPanel.Size = UDim2.new(0, 260, 0, targetH)
	end)
end

_G.AddAnnouncement = function(text)
	if not text or text == "" then return end

	local recent = {}
	for _, c in pairs(apList:GetChildren()) do
		if c:IsA("Frame") and c.Name == "AnnMsg" then
			table.insert(recent, c)
		end
	end
	table.sort(recent, function(a, b) return a.LayoutOrder > b.LayoutOrder end)
	local recentCount = 0
	for _, c in pairs(recent) do
		recentCount += 1
		if recentCount > 3 then break end
		local lbl = c:FindFirstChild("MsgText")
		if lbl and lbl.Text == text then
			return
		end
	end

	if #recent >= 6 then
		local oldest = nil
		for _, c in pairs(recent) do
			if not oldest or c.LayoutOrder < oldest.LayoutOrder then
				oldest = c
			end
		end
		if oldest then oldest:Destroy() end
	end

	local newOrder = 1
	for _, c in pairs(apList:GetChildren()) do
		if c:IsA("Frame") and c.Name == "AnnMsg" and c.LayoutOrder >= newOrder then
			newOrder = c.LayoutOrder + 1
		end
	end

	local msgFrame = Instance.new("Frame")
	msgFrame.Name = "AnnMsg"
	msgFrame.Size = UDim2.new(1, 0, 0, 0)
	msgFrame.BackgroundColor3 = Colors.Slot
	msgFrame.BorderSizePixel = 0
	msgFrame.LayoutOrder = newOrder
	msgFrame.AutomaticSize = Enum.AutomaticSize.Y
	msgFrame.ZIndex = 52
	msgFrame.Parent = apList

	local msgCorner = Instance.new("UICorner")
	msgCorner.CornerRadius = UDim.new(0, 6)
	msgCorner.Parent = msgFrame

	local msgPad = Instance.new("UIPadding")
	msgPad.PaddingTop = UDim.new(0, 8)
	msgPad.PaddingBottom = UDim.new(0, 8)
	msgPad.PaddingLeft = UDim.new(0, 8)
	msgPad.PaddingRight = UDim.new(0, 8)
	msgPad.Parent = msgFrame

	local msgLabel = Instance.new("TextLabel")
	msgLabel.Name = "MsgText"
	msgLabel.Size = UDim2.new(1, -45, 0, 0)
	msgLabel.Position = UDim2.new(0, 0, 0, 0)
	msgLabel.BackgroundTransparency = 1
	msgLabel.Text = text
	msgLabel.TextColor3 = Colors.Text
	msgLabel.Font = Enum.Font.Gotham
	msgLabel.TextSize = 12
	msgLabel.TextWrapped = true
	msgLabel.TextXAlignment = Enum.TextXAlignment.Left
	msgLabel.TextYAlignment = Enum.TextYAlignment.Top
	msgLabel.AutomaticSize = Enum.AutomaticSize.Y
	msgLabel.ZIndex = 53
	msgLabel.Parent = msgFrame

	local actionFrame = Instance.new("Frame")
	actionFrame.Name = "ActionFrame"
	actionFrame.Size = UDim2.new(0, 40, 0, 14)
	actionFrame.Position = UDim2.new(1, 0, 0, 0)
	actionFrame.AnchorPoint = Vector2.new(1, 0)
	actionFrame.BackgroundTransparency = 1
	actionFrame.ZIndex = 54
	actionFrame.Parent = msgFrame

	local actionList = Instance.new("UIListLayout")
	actionList.FillDirection = Enum.FillDirection.Horizontal
	actionList.VerticalAlignment = Enum.VerticalAlignment.Top
	actionList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	actionList.Padding = UDim.new(0, 6)
	actionList.Parent = actionFrame

	local likeBtn = Instance.new("ImageButton")
	likeBtn.Name = "LikeBtn"
	likeBtn.Size = UDim2.new(0, 14, 0, 14)
	likeBtn.BackgroundTransparency = 1
	likeBtn.Image = "rbxassetid://78703642436909"
	likeBtn.ImageColor3 = Color3.fromRGB(255, 255, 255)
	likeBtn.LayoutOrder = 1
	likeBtn.ZIndex = 55
	likeBtn.Parent = actionFrame

	local dislikeBtn = Instance.new("ImageButton")
	dislikeBtn.Name = "DislikeBtn"
	dislikeBtn.Size = UDim2.new(0, 14, 0, 14)
	dislikeBtn.BackgroundTransparency = 1
	dislikeBtn.Image = "rbxassetid://115295848024534"
	dislikeBtn.ImageColor3 = Color3.fromRGB(255, 255, 255)
	dislikeBtn.LayoutOrder = 2
	dislikeBtn.ZIndex = 55
	dislikeBtn.Parent = actionFrame

	local liked = false
	likeBtn.MouseButton1Click:Connect(function()
		liked = not liked
		if liked then
			likeBtn.Image = "rbxassetid://118652612472796"
			dislikeBtn.Image = "rbxassetid://115295848024534"
		else
			likeBtn.Image = "rbxassetid://78703642436909"
		end
	end)

	local disliked = false
	dislikeBtn.MouseButton1Click:Connect(function()
		disliked = not disliked
		if disliked then
			dislikeBtn.Image = "rbxassetid://127169986638010"
			likeBtn.Image = "rbxassetid://78703642436909"
		else
			dislikeBtn.Image = "rbxassetid://115295848024534"
		end
	end)

	msgFrame.BackgroundTransparency = 1
	TweenService:Create(msgFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0
	}):Play()

	refreshAnnouncPanelSize()

	if not AnnouncPanel.Visible and UnreadDot then
		UnreadDot.Visible = true
		unreadAnnouncements += 1
	end
end

apListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	refreshAnnouncPanelSize()
end)

AnnouncBtn.MouseButton1Click:Connect(function()
	if PanelRegistry.ChatCloseFn then
		PanelRegistry.ChatCloseFn()
	end

	local newVisible = not AnnouncPanel.Visible
	AnnouncPanel.Visible = newVisible

	if AnnouncPanel.Visible then
		if UnreadDot then UnreadDot.Visible = false end
		unreadAnnouncements = 0
		refreshAnnouncPanelSize()
	else
		AnnouncPanel.Size = UDim2.new(0, 260, 0, 42)
	end
end)

apCloseBtn.MouseButton1Click:Connect(function()
	AnnouncPanel.Visible = false
	if UnreadDot then UnreadDot.Visible = false end
	unreadAnnouncements = 0
	AnnouncPanel.Size = UDim2.new(0, 260, 0, 42)
end)

print("ZORX Hub - FULL FIX Loaded!")
