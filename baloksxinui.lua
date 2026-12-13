local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local OrionLib = {
	Elements = {},
	ThemeObjects = {},
	Connections = {},
	Flags = {},
	Themes = {
		Default = {
			Main = Color3.fromRGB(18, 18, 20),
			Second = Color3.fromRGB(28, 28, 32),
			Stroke = Color3.fromRGB(70, 70, 78),
			Divider = Color3.fromRGB(45, 45, 50),
			Text = Color3.fromRGB(235, 235, 235),
			TextDark = Color3.fromRGB(150, 150, 158),
			Accent = Color3.fromRGB(214, 199, 161),
			Active = Color3.fromRGB(232, 217, 176),
		},
	},
	SelectedTheme = "Default",
	Folder = nil,
	SaveCfg = false,
	LastDragEnd = 0,
	Globals = {
		HUDFrame = nil,
		NotifHolder = nil,
		ActiveNotifs = {},
		NotifyEnabled = true,
	},
	COLOR_ON = Color3.fromRGB(76, 175, 110),
	COLOR_OFF = Color3.fromRGB(199, 80, 80),
}

function OrionLib:Toggle()
	if tick() - self.LastDragEnd < 0.2 then
		return
	end
	local UI = game:GetService("CoreGui"):FindFirstChild("Orion") or (gethui and gethui():FindFirstChild("Orion"))
	if UI then
		local MainWindow = UI:FindFirstChild("Main")
		local OpenToggleBtn = UI:FindFirstChild("OrionOpenToggle")
		if MainWindow and OpenToggleBtn then
			local Visible = not MainWindow.Visible
			MainWindow.Visible = Visible
			OpenToggleBtn.Visible = not Visible
		end
	end
end

local Icons = {}

local Success, Response = pcall(function()
	Icons = HttpService:JSONDecode(
		game:HttpGetAsync("https://raw.githubusercontent.com/evoincorp/lucideblox/master/src/modules/util/icons.json")
	).icons
end)

if not Success then
	warn("\nOrion Library - Failed to load Feather Icons. Error code: " .. Response .. "\n")
end

local function GetIcon(IconName)
	if Icons[IconName] ~= nil then
		return Icons[IconName]
	else
		return nil
	end
end

local Orion = Instance.new("ScreenGui")
Orion.Name = "Orion"
if syn then
	syn.protect_gui(Orion)
	Orion.Parent = game.CoreGui
else
	Orion.Parent = gethui() or game.CoreGui
end

if gethui then
	for _, Interface in ipairs(gethui():GetChildren()) do
		if Interface.Name == Orion.Name and Interface ~= Orion then
			Interface:Destroy()
		end
	end
else
	for _, Interface in ipairs(game.CoreGui:GetChildren()) do
		if Interface.Name == Orion.Name and Interface ~= Orion then
			Interface:Destroy()
		end
	end
end

function OrionLib:IsRunning()
	if gethui then
		return Orion.Parent == gethui()
	else
		return Orion.Parent == game:GetService("CoreGui")
	end
end

local function AddConnection(Signal, Function)
	if not OrionLib:IsRunning() then
		return
	end
	local SignalConnect = Signal:Connect(Function)
	table.insert(OrionLib.Connections, SignalConnect)
	return SignalConnect
end

task.spawn(function()
	while OrionLib:IsRunning() do
		wait()
	end

	for _, Connection in next, OrionLib.Connections do
		Connection:Disconnect()
	end
end)

local LastDragEnd = 0
local function MakeDraggable(DragPoint, Main)
	pcall(function()
		local Dragging, MousePos, FramePos = false, nil, nil
		AddConnection(DragPoint.InputBegan, function(Input)
			if
				Input.UserInputType == Enum.UserInputType.MouseButton1
				or Input.UserInputType == Enum.UserInputType.Touch
			then
				Dragging = true
				MousePos = Input.Position
				FramePos = Main.Position
				Input.Changed:Connect(function()
					if Input.UserInputState == Enum.UserInputState.End then
						Dragging = false
						LastDragEnd = tick()
					end
				end)
			end
		end)
		AddConnection(UserInputService.InputChanged, function(Input)
			if
				Dragging
				and (
					Input.UserInputType == Enum.UserInputType.MouseMovement
					or Input.UserInputType == Enum.UserInputType.Touch
				)
			then
				local Delta = Input.Position - MousePos
				local Camera = workspace.CurrentCamera
				local ViewportSize = Camera and Camera.ViewportSize or Vector2.new(1920, 1080)
				local RawX = FramePos.X.Scale * ViewportSize.X + FramePos.X.Offset + Delta.X
				local RawY = FramePos.Y.Scale * ViewportSize.Y + FramePos.Y.Offset + Delta.Y

				local Size = Main.AbsoluteSize
				local Anchor = Main.AnchorPoint
				local MinX = Anchor.X * Size.X
				local MinY = Anchor.Y * Size.Y
				local MaxX = ViewportSize.X - ((1 - Anchor.X) * Size.X)
				local MaxY = ViewportSize.Y - ((1 - Anchor.Y) * Size.Y)
				local ClampedX = math.clamp(RawX, MinX, MaxX)
				local ClampedY = math.clamp(RawY, MinY, MaxY)

				Main.Position = UDim2.new(0, ClampedX, 0, ClampedY)
			end
		end)
	end)
end

local function Create(Name, Properties, Children)
	local Object = Instance.new(Name)
	for i, v in next, Properties or {} do
		Object[i] = v
	end
	for i, v in next, Children or {} do
		v.Parent = Object
	end
	return Object
end

local function CreateElement(ElementName, ElementFunction)
	OrionLib.Elements[ElementName] = function(...)
		return ElementFunction(...)
	end
end

local function MakeElement(ElementName, ...)
	local NewElement = OrionLib.Elements[ElementName](...)
	return NewElement
end

local function SetProps(Element, Props)
	for Property, Value in pairs(Props or {}) do
		Element[Property] = Value
	end
	return Element
end

local function SetChildren(Element, Children)
	for _, Child in pairs(Children or {}) do
		Child.Parent = Element
	end
	return Element
end

local function Round(Number, Factor)
	local Result = math.floor(Number / Factor + (math.sign(Number) * 0.5)) * Factor
	if Result < 0 then
		Result = Result + Factor
	end
	return Result
end

local function ReturnProperty(Object)
	if Object:IsA("Frame") or Object:IsA("TextButton") then
		return "BackgroundColor3"
	end
	if Object:IsA("ScrollingFrame") then
		return "ScrollBarImageColor3"
	end
	if Object:IsA("UIStroke") then
		return "Color"
	end
	if Object:IsA("TextLabel") or Object:IsA("TextBox") then
		return "TextColor3"
	end
	if Object:IsA("ImageLabel") or Object:IsA("ImageButton") then
		return "ImageColor3"
	end
end

local function AddThemeObject(Object, Type)
	if not OrionLib.ThemeObjects[Type] then
		OrionLib.ThemeObjects[Type] = {}
	end
	table.insert(OrionLib.ThemeObjects[Type], Object)
	Object[ReturnProperty(Object)] = OrionLib.Themes[OrionLib.SelectedTheme][Type]

	if Type == "Main" then
		Object.BackgroundTransparency = 0.15
	elseif Type == "Second" then
		Object.BackgroundTransparency = 0.25
	end

	return Object
end

local function SetTheme()
	for Name, Type in pairs(OrionLib.ThemeObjects) do
		for _, Object in pairs(Type) do
			Object[ReturnProperty(Object)] = OrionLib.Themes[OrionLib.SelectedTheme][Name]
		end
	end
end

local function PackColor(Color)
	return { R = Color.R * 255, G = Color.G * 255, B = Color.B * 255 }
end

local function UnpackColor(Color)
	return Color3.fromRGB(Color.R, Color.G, Color.B)
end

local function LoadCfg(Config)
	local Data = HttpService:JSONDecode(Config)
	for a, b in pairs(Data) do
		if OrionLib.Flags[a] then
			spawn(function()
				if OrionLib.Flags[a].Type == "Colorpicker" then
					OrionLib.Flags[a]:Set(UnpackColor(b))
				else
					OrionLib.Flags[a]:Set(b)
				end
			end)
		else
			warn("Orion Library Config Loader - Could not find ", a, b)
		end
	end
end

local function SaveCfg(Name)
	if not OrionLib.SaveCfg then
		return
	end
	local Data = {}
	for i, v in pairs(OrionLib.Flags) do
		if v.Save then
			if v.Type == "Colorpicker" then
				Data[i] = PackColor(v.Value)
			else
				Data[i] = v.Value
			end
		end
	end
	writefile(OrionLib.Folder .. "/" .. Name .. ".lua", tostring(HttpService:JSONEncode(Data)))
end

local WhitelistedMouse =
	{ Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.MouseButton3 }
local BlacklistedKeys = {
	Enum.KeyCode.Unknown,
	Enum.KeyCode.W,
	Enum.KeyCode.A,
	Enum.KeyCode.S,
	Enum.KeyCode.D,
	Enum.KeyCode.Up,
	Enum.KeyCode.Left,
	Enum.KeyCode.Down,
	Enum.KeyCode.Right,
	Enum.KeyCode.Slash,
	Enum.KeyCode.Tab,
	Enum.KeyCode.Backspace,
	Enum.KeyCode.Escape,
}

local function CheckKey(Table, Key)
	for _, v in next, Table do
		if v == Key then
			return true
		end
	end
end

CreateElement("Corner", function(Scale, Offset)
	local Corner = Create("UICorner", {
		CornerRadius = UDim.new(Scale or 0, Offset or 10),
	})
	return Corner
end)

CreateElement("Stroke", function(Color, Thickness)
	local Stroke = Create("UIStroke", {
		Color = Color or Color3.fromRGB(255, 255, 255),
		Thickness = Thickness or 1,
	})
	return Stroke
end)

CreateElement("List", function(Scale, Offset)
	local List = Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(Scale or 0, Offset or 0),
	})
	return List
end)

CreateElement("Padding", function(Bottom, Left, Right, Top)
	local Padding = Create("UIPadding", {
		PaddingBottom = UDim.new(0, Bottom or 4),
		PaddingLeft = UDim.new(0, Left or 4),
		PaddingRight = UDim.new(0, Right or 4),
		PaddingTop = UDim.new(0, Top or 4),
	})
	return Padding
end)

CreateElement("TFrame", function()
	local TFrame = Create("Frame", {
		BackgroundTransparency = 1,
	})
	return TFrame
end)

CreateElement("Frame", function(Color)
	local Frame = Create("Frame", {
		BackgroundColor3 = Color or Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	})
	return Frame
end)

CreateElement("RoundFrame", function(Color, Scale, Offset)
	local Frame = Create("Frame", {
		BackgroundColor3 = Color or Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	}, {
		Create("UICorner", {
			CornerRadius = UDim.new(0, math.min(Offset, 2)),
		}),
	})
	return Frame
end)

CreateElement("Button", function()
	local Button = Create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	return Button
end)

CreateElement("ScrollFrame", function(Color, Width)
	local ScrollFrame = Create("ScrollingFrame", {
		BackgroundTransparency = 1,
		MidImage = "rbxassetid://7445543667",
		BottomImage = "rbxassetid://7445543667",
		TopImage = "rbxassetid://7445543667",
		ScrollBarImageColor3 = Color,
		BorderSizePixel = 0,
		ScrollBarThickness = Width,
		CanvasSize = UDim2.new(0, 0, 0, 0),
	})
	return ScrollFrame
end)

CreateElement("Image", function(ImageID)
	local ImageNew = Create("ImageLabel", {
		Image = ImageID,
		BackgroundTransparency = 1,
	})

	if GetIcon(ImageID) ~= nil then
		ImageNew.Image = GetIcon(ImageID)
	end

	return ImageNew
end)

CreateElement("ImageButton", function(ImageID)
	local Image = Create("ImageButton", {
		Image = ImageID,
		BackgroundTransparency = 1,
	})
	return Image
end)

CreateElement("Label", function(Text, TextSize, Transparency)
	local Label = Create("TextLabel", {
		Text = Text or "",
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextTransparency = Transparency or 0,
		TextSize = TextSize or 15,
		Font = Enum.Font.Gotham,
		RichText = true,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return Label
end)

CreateElement("FloatingButton", function(Config)
	Config = Config or {}
	Config.Name = Config.Name or "Floating Button"
	Config.Icon = Config.Icon or ""
	Config.Callback = Config.Callback or function() end

	local Btn = Instance.new("TextButton")
	Btn.Name = "FloatingButton"
	Btn.BackgroundColor3 = Color3.fromRGB(30, 50, 70)
	Btn.Text = ""
	Btn.Active = false
	Btn.Parent = Orion

	Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 12)

	local Gradient = Instance.new("UIGradient", Btn)
	Gradient.Color = ColorSequence.new(Color3.fromRGB(100, 180, 230), Color3.fromRGB(40, 80, 120))
	Gradient.Rotation = 45

	local Stroke = Instance.new("UIStroke", Btn)
	Stroke.Color = Color3.fromRGB(255, 255, 255)
	Stroke.Transparency = 0.5
	Stroke.Thickness = 1.5

	local Icon = Instance.new("ImageLabel")
	Icon.Name = "Icon"
	Icon.BackgroundTransparency = 1
	Icon.Size = UDim2.new(0, 24, 0, 24)
	Icon.Image = Config.Icon
	Icon.Parent = Btn

	local TextLabel = Instance.new("TextLabel")
	TextLabel.Name = "Text"
	TextLabel.BackgroundTransparency = 1
	TextLabel.Text = Config.Name
	TextLabel.TextColor3 = Color3.fromRGB(240, 240, 255)
	TextLabel.Font = Enum.Font.GothamBold
	TextLabel.TextSize = 14
	TextLabel.TextXAlignment = Enum.TextXAlignment.Left
	TextLabel.Parent = Btn

	local OriginalSize

	local function UpdateSize()
		task.wait()
		local padding = 14
		local iconWidth = (Config.Icon ~= "" and 36 or 0)
		local textWidth = TextLabel.TextBounds.X
		local totalWidth = textWidth + iconWidth + padding * 2
		totalWidth = math.max(totalWidth, 56)

		OriginalSize = UDim2.new(0, totalWidth, 0, 50)
		Btn.Size = OriginalSize

		if Config.Icon ~= "" then
			Icon.Position = UDim2.new(0, padding, 0.5, -12)
			TextLabel.Position = UDim2.new(0, padding + 36, 0.5, -7)
		else
			TextLabel.Position = UDim2.new(0.5, -textWidth / 2 - 4, 0.5, -7)
		end
		TextLabel.Size = UDim2.new(0, textWidth + 4, 0, 14)
	end

	UpdateSize()

	Btn.MouseEnter:Connect(function()
		if OriginalSize then
			TweenService:Create(Btn, TweenInfo.new(0.25, Enum.EasingStyle.Quint), {
				Size = UDim2.new(0, OriginalSize.X.Offset + 8, 0, 55),
			}):Play()
		end
	end)

	Btn.MouseLeave:Connect(function()
		if OriginalSize then
			Btn.Size = OriginalSize
		end
	end)

	Btn.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			Config.Callback()
		end
	end)

	TextLabel:GetPropertyChangedSignal("Text"):Connect(UpdateSize)

	MakeDraggable(Btn, Btn)

	return Btn
end)

local function UpdateHUDGradients()
	local theme = OrionLib.Themes[OrionLib.SelectedTheme]
	local t = tick() * 2
	local phase = (math.sin(t) + 1) / 2
	local c1 = theme.Accent:Lerp(theme.Active, phase)
	local c2 = theme.Active:Lerp(Color3.new(1, 1, 1), phase * 0.3)
	local c3 = theme.Accent:Lerp(theme.Active, 1 - phase)
	local seq = ColorSequence.new{ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(0.5, c2), ColorSequenceKeypoint.new(1, c3)}
	for _, gradient in pairs(OrionLib.Globals.HUDGradients or {}) do
		if gradient and gradient.Parent then
			gradient.Color = seq
			gradient.Rotation = -90
		end
	end
end

RunService.RenderStepped:Connect(UpdateHUDGradients)

function OrionLib:AddStatus(name)
	local HUDFrame = self.Globals.HUDFrame
	if not HUDFrame then return end
	if HUDFrame:FindFirstChild(name) then return end

	local font = Enum.Font.GothamBold
	local textSize = 18
	local w = TextService:GetTextSize(name, textSize, font, Vector2.new(1000, 1000)).X

	local Wrap = Instance.new("Frame")
	Wrap.Name = name
	Wrap.Parent = HUDFrame
	Wrap.BackgroundTransparency = 1
	Wrap.Size = UDim2.new(0, w + 14, 0, 22)
	Wrap.LayoutOrder = -math.floor(w)

	local Cont = Instance.new("Frame")
	Cont.Name = "Container"
	Cont.Parent = Wrap
	Cont.BackgroundTransparency = 1
	Cont.Size = UDim2.new(1, 0, 1, 0)
	Cont.Position = UDim2.new(1, 50, 0, 0)
	Cont.ClipsDescendants = true

	local Bar = Instance.new("Frame")
	Bar.Parent = Cont
	Bar.Size = UDim2.new(0, 3, 1, 0)
	Bar.Position = UDim2.new(1, -3, 0, 0)
	Bar.BackgroundColor3 = Color3.new(1, 1, 1)
	Bar.ZIndex = 2
	local Grad = Instance.new("UIGradient")
	Grad.Parent = Bar
	Grad.Rotation = -90
	Grad.Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, self.Themes[self.SelectedTheme].Accent),
		ColorSequenceKeypoint.new(1, self.Themes[self.SelectedTheme].Active)
	}

	local Lab = Instance.new("TextLabel")
	Lab.Parent = Cont
	Lab.Text = name
	Lab.Font = font
	Lab.TextSize = textSize
	Lab.TextColor3 = Color3.fromRGB(235, 235, 235)
	Lab.BackgroundTransparency = 1
	Lab.Size = UDim2.new(1, -10, 1, 0)
	Lab.TextXAlignment = Enum.TextXAlignment.Right
	Lab.ZIndex = 1

	pcall(function()
		local Shadow = Instance.new("UIShadow")
		Shadow.Mode = Enum.ApplyShadowMode.Text
		Shadow.Color = Color3.new(0, 0, 0)
		Shadow.BlurRadius = UDim.new(0, 6)
		Shadow.Offset = UDim2.fromOffset(0, 2)
		Shadow.Transparency = 0.5
		Shadow.Parent = Lab
	end)

	TweenService:Create(Cont, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), {
		Position = UDim2.new(0, 0, 0, 0)
	}):Play()
end

function OrionLib:RemoveStatus(name)
	local HUDFrame = self.Globals.HUDFrame
	if not HUDFrame then return end
	local old = HUDFrame:FindFirstChild(name)
	if not old then return end
	local cont = old:FindFirstChild("Container")
	if cont then
		local out = TweenService:Create(cont, TweenInfo.new(0.3), {Position = UDim2.new(1, 50, 0, 0)})
		out:Play()
		out.Completed:Connect(function()
			if old and old.Parent then old:Destroy() end
		end)
		task.delay(0.2, function()
			if old and old.Parent then old:Destroy() end
		end)
	else
		old:Destroy()
	end
end

function OrionLib:Notify(title, status)
	if not self.Globals.NotifyEnabled then return end
	local NotifHolder = self.Globals.NotifHolder
	if not NotifHolder then return end

	local isSuccess = (status == true)
	local isError = (status == false)
	local isInfo = (status == "info" or status == "information")

	local bgColor = self.Themes[self.SelectedTheme].Main
	local bgTrans = 0.05
	local barColor = Color3.fromRGB(138, 138, 138)

	if isSuccess then
		barColor = Color3.fromRGB(76, 175, 110)
	elseif isError then
		barColor = Color3.fromRGB(199, 80, 80)
	else
		bgColor = Color3.fromRGB(150, 150, 150)
		bgTrans = 0.7
	end

	local NOTIF_W, NOTIF_H, GAP = 240, 56, 10
	local Frame = Instance.new("Frame")
	Frame.Parent = NotifHolder
	Frame.BackgroundColor3 = bgColor
	Frame.BackgroundTransparency = bgTrans
	Frame.Size = UDim2.new(0, NOTIF_W, 0, NOTIF_H)
	Frame.AnchorPoint = Vector2.new(1, 1)
	Frame.ZIndex = 101
	Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 2)

	local stroke = Instance.new("UIStroke")
	stroke.Color = isInfo and Color3.fromRGB(200, 200, 200) or self.Themes[self.SelectedTheme].Stroke
	stroke.Thickness = 1
	stroke.Transparency = isInfo and 0.5 or 0
	stroke.Parent = Frame

	local Bar = Instance.new("Frame")
	Bar.Parent = Frame
	Bar.Size = UDim2.new(0, 3, 1, 0)
	Bar.Position = UDim2.new(0, 0, 0, 0)
	Bar.BackgroundColor3 = barColor
	Bar.BorderSizePixel = 0
	Bar.ZIndex = 102

	local TL = Instance.new("TextLabel")
	TL.Parent = Frame
	TL.Text = title
	TL.Font = Enum.Font.GothamBold
	TL.TextSize = 16
	TL.TextColor3 = self.Themes[self.SelectedTheme].Text
	TL.BackgroundTransparency = 1
	TL.Size = UDim2.new(1, -30, 0, 22)
	TL.Position = UDim2.new(0, 12, 0, 8)
	TL.TextXAlignment = Enum.TextXAlignment.Left
	TL.ZIndex = 102

	local SL = Instance.new("TextLabel")
	SL.Parent = Frame
	if isSuccess then
		SL.Text = "已开启 / 成功"
	elseif isError then
		SL.Text = "已关闭 / 失败"
	else
		SL.Text = "信息 / Information"
	end
	SL.Font = Enum.Font.GothamMedium
	SL.TextSize = 13
	SL.TextColor3 = isSuccess and self.COLOR_ON or isError and self.COLOR_OFF or Color3.fromRGB(220, 220, 220)
	SL.BackgroundTransparency = 1
	SL.Size = UDim2.new(1, -30, 0, 18)
	SL.Position = UDim2.new(0, 12, 0, 30)
	SL.TextXAlignment = Enum.TextXAlignment.Left
	SL.ZIndex = 102

	local TF = Instance.new("Frame")
	TF.Parent = Frame
	TF.Size = UDim2.new(1, -28, 0, 2)
	TF.Position = UDim2.new(0.5, 0, 1, -6)
	TF.AnchorPoint = Vector2.new(0.5, 1)
	TF.BackgroundColor3 = self.Themes[self.SelectedTheme].Stroke
	Instance.new("UICorner", TF).CornerRadius = UDim.new(1, 0)

	local TFi = Instance.new("Frame")
	TFi.Parent = TF
	TFi.Size = UDim2.new(1, 0, 1, 0)
	TFi.BackgroundColor3 = barColor
	Instance.new("UICorner", TFi).CornerRadius = UDim.new(1, 0)

	local yOffset = 0
	for i = #self.Globals.ActiveNotifs, 1, -1 do
		local n = self.Globals.ActiveNotifs[i]
		if n.Parent then
			TweenService:Create(n, TweenInfo.new(0.3), {Position = UDim2.new(1, 0, 1, -yOffset)}):Play()
			yOffset = yOffset + NOTIF_H + GAP
		end
	end
	Frame.Position = UDim2.new(1, 300, 1, -yOffset)
	table.insert(self.Globals.ActiveNotifs, Frame)

	TweenService:Create(Frame, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, 0, 1, -yOffset)
	}):Play()

	local tw = TweenService:Create(TFi, TweenInfo.new(3, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 1, 0)})
	tw:Play()
	tw.Completed:Connect(function()
		for i, v in ipairs(self.Globals.ActiveNotifs) do
			if v == Frame then table.remove(self.Globals.ActiveNotifs, i); break end
		end
		local out = TweenService:Create(Frame, TweenInfo.new(0.28), {
			Position = Frame.Position + UDim2.new(0, 300, 0, 0)
		})
		out:Play()
		out.Completed:Connect(function() Frame:Destroy() end)
		task.wait(0.05)
		local y = 0
		for i = #self.Globals.ActiveNotifs, 1, -1 do
			local n = self.Globals.ActiveNotifs[i]
			if n.Parent then
				TweenService:Create(n, TweenInfo.new(0.3), {Position = UDim2.new(1, 0, 1, -y)}):Play()
				y = y + NOTIF_H + GAP
			end
		end
	end)
end

function OrionLib:Init()
	if OrionLib.SaveCfg then
		pcall(function()
			if isfile(OrionLib.Folder .. "/" .. game.GameId .. ".lua") then
				LoadCfg(readfile(OrionLib.Folder .. "/" .. game.GameId .. ".lua"))
				OrionLib:Notify("配置", "info")
			end
		end)
	end
end

function OrionLib:MakeWindow(WindowConfig)
	local FirstTab = true
	local Minimized = false
	local Loaded = false
	local UIHidden = false

	WindowConfig = WindowConfig or {}
	WindowConfig.Name = WindowConfig.Name or "Orion Library"
	WindowConfig.ConfigFolder = WindowConfig.ConfigFolder or WindowConfig.Name
	WindowConfig.SaveConfig = WindowConfig.SaveConfig or false
	WindowConfig.HidePremium = WindowConfig.HidePremium or false
	if WindowConfig.IntroEnabled == nil then
		WindowConfig.IntroEnabled = true
	end
	WindowConfig.IntroText = WindowConfig.IntroText or "Orion Library"
	WindowConfig.CloseCallback = WindowConfig.CloseCallback or function() end
	WindowConfig.ShowIcon = WindowConfig.ShowIcon or false
	WindowConfig.Icon = WindowConfig.Icon or "rbxassetid://8834748103"
	WindowConfig.IntroIcon = WindowConfig.IntroIcon or "rbxassetid://8834748103"
	OrionLib.Folder = WindowConfig.ConfigFolder
	OrionLib.SaveCfg = WindowConfig.SaveConfig

	if WindowConfig.SaveConfig then
		if not isfolder(WindowConfig.ConfigFolder) then
			makefolder(WindowConfig.ConfigFolder)
		end
	end

	-- HUD 容器
	local HUDFrame = Create("Frame", {
		Parent = Orion,
		Position = UDim2.new(1, -20, 0, 50),
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, 300, 1, -60),
		BackgroundTransparency = 1,
	})
	local HUDLayout = Create("UIListLayout", {
		Parent = HUDFrame,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	OrionLib.Globals.HUDFrame = HUDFrame
	OrionLib.Globals.HUDGradients = {}

	-- 通知容器
	local NotifHolder = Create("Frame", {
		Parent = Orion,
		Position = UDim2.new(1, -16, 1, -16),
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.new(0, 260, 1, -100),
		BackgroundTransparency = 1,
		ZIndex = 1000,
	})
	OrionLib.Globals.NotifHolder = NotifHolder

	local TabHolder = AddThemeObject(
		SetChildren(
			SetProps(MakeElement("ScrollFrame", Color3.fromRGB(255, 255, 255), 4), {
				Size = UDim2.new(1, 0, 1, -50),
			}),
			{
				MakeElement("List"),
				MakeElement("Padding", 8, 0, 0, 8),
			}
		),
		"Divider"
	)

	AddConnection(TabHolder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		TabHolder.CanvasSize = UDim2.new(0, 0, 0, TabHolder.UIListLayout.AbsoluteContentSize.Y + 16)
	end)

	local CloseBtn = SetChildren(
		SetProps(MakeElement("Button"), {
			Size = UDim2.new(0.5, 0, 1, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			BackgroundTransparency = 1,
		}),
		{
			AddThemeObject(
				SetProps(MakeElement("Image", "rbxassetid://7072725342"), {
					Position = UDim2.new(0, 9, 0, 6),
					Size = UDim2.new(0, 18, 0, 18),
				}),
				"Text"
			),
		}
	)

	local MinimizeBtn = SetChildren(
		SetProps(MakeElement("Button"), {
			Size = UDim2.new(0.5, 0, 1, 0),
			BackgroundTransparency = 1,
		}),
		{
			AddThemeObject(
				SetProps(MakeElement("Image", "rbxassetid://7072719338"), {
					Position = UDim2.new(0, 9, 0, 6),
					Size = UDim2.new(0, 18, 0, 18),
					Name = "Ico",
				}),
				"Text"
			),
		}
	)

	local DragPoint = SetProps(MakeElement("TFrame"), {
		Size = UDim2.new(1, 0, 0, 50),
	})

	local WindowStuff = AddThemeObject(
		SetChildren(
			SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 10), {
				Size = UDim2.new(0, 150, 1, -50),
				Position = UDim2.new(0, 0, 0, 50),
			}),
			{
				AddThemeObject(
					SetProps(MakeElement("Frame"), {
						Size = UDim2.new(1, 0, 0, 10),
						Position = UDim2.new(0, 0, 0, 0),
					}),
					"Second"
				),
				AddThemeObject(
					SetProps(MakeElement("Frame"), {
						Size = UDim2.new(0, 10, 1, 0),
						Position = UDim2.new(1, -10, 0, 0),
					}),
					"Second"
				),
				AddThemeObject(
					SetProps(MakeElement("Frame"), {
						Size = UDim2.new(0, 1, 1, 0),
						Position = UDim2.new(1, -1, 0, 0),
					}),
					"Stroke"
				),
				TabHolder,
				SetChildren(
					SetProps(MakeElement("TFrame"), {
						Size = UDim2.new(1, 0, 0, 50),
						Position = UDim2.new(0, 0, 1, -50),
					}),
					{
						AddThemeObject(
							SetProps(MakeElement("Frame"), {
								Size = UDim2.new(1, 0, 0, 1),
							}),
							"Stroke"
						),
						AddThemeObject(
							SetChildren(
								SetProps(MakeElement("Frame"), {
									AnchorPoint = Vector2.new(0, 0.5),
									Size = UDim2.new(0, 32, 0, 32),
									Position = UDim2.new(0, 10, 0.5, 0),
								}),
								{
									SetProps(
										MakeElement(
											"Image",
											"https://www.roblox.com/headshot-thumbnail/image?userId="
												.. LocalPlayer.UserId
												.. "&width=420&height=420&format=png"
										),
										{
											Size = UDim2.new(1, 0, 1, 0),
										}
									),
									AddThemeObject(
										SetProps(MakeElement("Image", "rbxassetid://4031889928"), {
											Size = UDim2.new(1, 0, 1, 0),
										}),
										"Second"
									),
									MakeElement("Corner", 1),
								}
							),
							"Divider"
						),
						SetChildren(
							SetProps(MakeElement("TFrame"), {
								AnchorPoint = Vector2.new(0, 0.5),
								Size = UDim2.new(0, 32, 0, 32),
								Position = UDim2.new(0, 10, 0.5, 0),
							}),
							{
								AddThemeObject(MakeElement("Stroke"), "Stroke"),
								MakeElement("Corner", 1),
							}
						),
						AddThemeObject(
							SetProps(
								MakeElement("Label", LocalPlayer.DisplayName, WindowConfig.HidePremium and 14 or 13),
								{
									Size = UDim2.new(1, -60, 0, 13),
									Position = WindowConfig.HidePremium and UDim2.new(0, 50, 0, 19)
										or UDim2.new(0, 50, 0, 12),
									Font = Enum.Font.GothamBold,
									ClipsDescendants = true,
								}
							),
							"Text"
						),
						AddThemeObject(
							SetProps(MakeElement("Label", "", 12), {
								Size = UDim2.new(1, -60, 0, 12),
								Position = UDim2.new(0, 50, 1, -25),
								Visible = not WindowConfig.HidePremium,
							}),
							"TextDark"
						),
					}
				),
			}
		),
		"Second"
	)

	local WindowName = AddThemeObject(
		SetProps(MakeElement("Label", WindowConfig.Name, 14), {
			Size = UDim2.new(1, -120, 0, 22),
			Position = UDim2.new(0, 25, 0, 4),
			Font = Enum.Font.GothamBlack,
			TextSize = 18,
		}),
		"Text"
	)

	local WindowSubTitle = nil
	if WindowConfig.SubTitle and WindowConfig.SubTitle ~= "" then
		WindowSubTitle = SetProps(MakeElement("Label", WindowConfig.SubTitle, 12), {
			Size = UDim2.new(1, -120, 0, 14),
			Position = UDim2.new(0, 25, 0, 26),
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(160, 190, 210),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end

	local WindowTopBarLine = AddThemeObject(
		SetProps(MakeElement("Frame"), {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
		}),
		"Stroke"
	)

	local WindowHolder = Create("Frame", {
		Name = "MainHolder",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = Orion,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
	})

	local WindowScale = Instance.new("UIScale")
	WindowScale.Parent = WindowHolder
	WindowScale.Scale = 1

	local MainWindow = AddThemeObject(
		SetChildren(
			SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 10), {
				Parent = Orion,
				Position = UDim2.new(0.5, -307, 0.5, -172),
				Size = UDim2.new(0, 615, 0, 344),
				BackgroundTransparency = 0.15,
				ClipsDescendants = true,
				Active = true,
				Draggable = false,
			}),
			{
				SetChildren(
					SetProps(MakeElement("TFrame"), {
						Size = UDim2.new(1, 0, 0, 50),
						Name = "TopBar",
					}),
					{
						WindowName,
						WindowSubTitle,
						WindowTopBarLine,
						AddThemeObject(
							SetChildren(
								SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 7), {
									Size = UDim2.new(0, 70, 0, 30),
									Position = UDim2.new(1, -90, 0, 10),
								}),
								{
									AddThemeObject(MakeElement("Stroke"), "Stroke"),
									AddThemeObject(
										SetProps(MakeElement("Frame"), {
											Size = UDim2.new(0, 1, 1, 0),
											Position = UDim2.new(0.5, 0, 0, 0),
										}),
										"Stroke"
									),
									CloseBtn,
									MinimizeBtn,
								}
							),
							"Second"
						),
					}
				),
				DragPoint,
				WindowStuff,
			}
		),
		"Main"
	)

	if WindowConfig.ShowIcon then
		WindowName.Position = UDim2.new(0, 50, 0, -24)
		local WindowIcon = SetProps(MakeElement("Image", WindowConfig.Icon), {
			Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(0, 25, 0, 15),
		})
		WindowIcon.Parent = MainWindow.TopBar
	end

	MakeDraggable(DragPoint, MainWindow)
	local function CalcUIScale()
		local cam = workspace.CurrentCamera
		if not cam then return 0.8 end
		local vp = cam.ViewportSize
		local sH = (vp.Y * 0.61) / 344
		local sW = (vp.X * 0.92) / 615
		return math.max(0.35, math.min(sH, sW))
	end

	local function ApplyUIScale()
		local s = CalcUIScale()
		WindowScale.Scale = s
		WindowHolder.Size = UDim2.new(0, 615, 0, 344)
	end

	ApplyUIScale()

	AddConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), ApplyUIScale)

	local OpenToggleBtn = Create("TextButton", {
		Name = "OrionOpenToggle",
		Size = UDim2.new(0, 50, 0, 50),
		Position = UDim2.new(0, 20, 0.5, -25),
		BackgroundColor3 = Color3.fromRGB(20, 35, 50),
		Text = "UI",
		TextColor3 = Color3.fromRGB(255, 255, 255),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Visible = false,
		Active = true,
		Parent = Orion,
	})

	Instance.new("UICorner", OpenToggleBtn).CornerRadius = UDim.new(0, 12)

	local Gradient = Instance.new("UIGradient", OpenToggleBtn)
	Gradient.Color = ColorSequence.new(Color3.fromRGB(100, 180, 230), Color3.fromRGB(40, 80, 120))
	Gradient.Rotation = 45

	local Stroke = Instance.new("UIStroke", OpenToggleBtn)
	Stroke.Color = Color3.fromRGB(255, 255, 255)
	Stroke.Transparency = 0.5
	Stroke.Thickness = 1.5

	OpenToggleBtn.MouseEnter:Connect(function()
		TweenService:Create(OpenToggleBtn, TweenInfo.new(0.3), { Size = UDim2.new(0, 55, 0, 55) }):Play()
	end)

	OpenToggleBtn.MouseLeave:Connect(function()
		TweenService:Create(OpenToggleBtn, TweenInfo.new(0.3), { Size = UDim2.new(0, 50, 0, 50) }):Play()
	end)

	OpenToggleBtn.MouseButton1Click:Connect(function()
		OrionLib:Toggle()
	end)

	MakeDraggable(OpenToggleBtn, OpenToggleBtn)

	local function SetUIVisibility(visible)
		MainWindow.Visible = visible
		UIHidden = not visible
		OpenToggleBtn.Visible = not visible
	end

	AddConnection(CloseBtn.MouseButton1Up, function()
		SetUIVisibility(false)
		OrionLib:Notify("界面隐藏", "info")
		WindowConfig.CloseCallback()
	end)

	AddConnection(OpenToggleBtn.MouseButton1Click, function()
		SetUIVisibility(true)
	end)

	AddConnection(UserInputService.InputBegan, function(Input)
		if Input.KeyCode == Enum.KeyCode.RightShift and UIHidden then
			SetUIVisibility(true)
		end
	end)

	AddConnection(UserInputService.InputBegan, function(Input)
		if Input.KeyCode == Enum.KeyCode.RightShift and UIHidden then
			MainWindow.Visible = true
		end
	end)

	AddConnection(MinimizeBtn.MouseButton1Up, function()
		if Minimized then
			TweenService:Create(
				MainWindow,
				TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Size = UDim2.new(0, 615, 0, 344) }
			):Play()
			MinimizeBtn.Ico.Image = "rbxassetid://7072719338"
			wait(0.02)
			MainWindow.ClipsDescendants = false
			WindowStuff.Visible = true
			WindowTopBarLine.Visible = true
		else
			MainWindow.ClipsDescendants = true
			WindowTopBarLine.Visible = false
			MinimizeBtn.Ico.Image = "rbxassetid://7072720870"

			TweenService:Create(
				MainWindow,
				TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Size = UDim2.new(0, WindowName.TextBounds.X + 140, 0, 50) }
			):Play()
			wait(0.1)
			WindowStuff.Visible = false
		end
		Minimized = not Minimized
	end)

	local function LoadSequence()
		MainWindow.Visible = false
		local LoadSequenceLogo = SetProps(MakeElement("Image", WindowConfig.IntroIcon), {
			Parent = Orion,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.4, 0),
			Size = UDim2.new(0, 28, 0, 28),
			ImageColor3 = Color3.fromRGB(255, 255, 255),
			ImageTransparency = 1,
		})

		local LoadSequenceText = SetProps(MakeElement("Label", WindowConfig.IntroText, 14), {
			Parent = Orion,
			Size = UDim2.new(1, 0, 1, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 19, 0.5, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Enum.Font.GothamBold,
			TextTransparency = 1,
		})

		TweenService:Create(
			LoadSequenceLogo,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ ImageTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0) }
		):Play()
		wait(0.8)
		TweenService:Create(
			LoadSequenceLogo,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, -(LoadSequenceText.TextBounds.X / 2), 0.5, 0) }
		):Play()
		wait(0.3)
		TweenService:Create(
			LoadSequenceText,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ TextTransparency = 0 }
		):Play()
		wait(2)
		TweenService:Create(
			LoadSequenceText,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ TextTransparency = 1 }
		):Play()
		MainWindow.Visible = true
		LoadSequenceLogo:Destroy()
		LoadSequenceText:Destroy()
	end

	if WindowConfig.IntroEnabled then
		LoadSequence()
	end

	local TabFunction = {}
	function TabFunction:MakeTab(TabConfig)
		TabConfig = TabConfig or {}
		TabConfig.Name = TabConfig.Name or "Tab"
		TabConfig.Icon = TabConfig.Icon or ""
		TabConfig.PremiumOnly = TabConfig.PremiumOnly or false

		local TabFrame = SetChildren(
			SetProps(MakeElement("Button"), {
				Size = UDim2.new(1, 0, 0, 30),
				Parent = TabHolder,
			}),
			{
				AddThemeObject(
					SetProps(MakeElement("Image", TabConfig.Icon), {
						AnchorPoint = Vector2.new(0, 0.5),
						Size = UDim2.new(0, 18, 0, 18),
						Position = UDim2.new(0, 10, 0.5, 0),
						ImageTransparency = 0.4,
						Name = "Ico",
					}),
					"Text"
				),
				AddThemeObject(
					SetProps(MakeElement("Label", TabConfig.Name, 14), {
						Size = UDim2.new(1, -35, 1, 0),
						Position = UDim2.new(0, 35, 0, 0),
						Font = Enum.Font.GothamSemibold,
						TextTransparency = 0.4,
						Name = "Title",
					}),
					"Text"
				),
			}
		)

		if GetIcon(TabConfig.Icon) ~= nil then
			TabFrame.Ico.Image = GetIcon(TabConfig.Icon)
		end

		local Container = AddThemeObject(
			SetChildren(
				SetProps(MakeElement("ScrollFrame", Color3.fromRGB(255, 255, 255), 5), {
					Size = UDim2.new(1, -150, 1, -50),
					Position = UDim2.new(0, 150, 0, 50),
					Parent = MainWindow,
					Visible = false,
					Name = "ItemContainer",
				}),
				{
					MakeElement("List", 0, 6),
					MakeElement("Padding", 15, 10, 10, 15),
				}
			),
			"Divider"
		)

		AddConnection(Container.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Container.CanvasSize = UDim2.new(0, 0, 0, Container.UIListLayout.AbsoluteContentSize.Y + 30)
		end)

		if FirstTab then
			FirstTab = false
			TabFrame.Ico.ImageTransparency = 0
			TabFrame.Title.TextTransparency = 0
			TabFrame.Title.Font = Enum.Font.GothamBlack
			Container.Visible = true
		end

		AddConnection(TabFrame.MouseButton1Click, function()
			for _, Tab in next, TabHolder:GetChildren() do
				if Tab:IsA("TextButton") then
					Tab.Title.Font = Enum.Font.GothamSemibold
					TweenService:Create(
						Tab.Ico,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ ImageTransparency = 0.4 }
					):Play()
					TweenService:Create(
						Tab.Title,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ TextTransparency = 0.4 }
					):Play()
				end
			end
			for _, ItemContainer in next, MainWindow:GetChildren() do
				if ItemContainer.Name == "ItemContainer" then
					ItemContainer.Visible = false
				end
			end
			TweenService:Create(
				TabFrame.Ico,
				TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ ImageTransparency = 0 }
			):Play()
			TweenService:Create(
				TabFrame.Title,
				TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ TextTransparency = 0 }
			):Play()
			TabFrame.Title.Font = Enum.Font.GothamBlack
			Container.Visible = true
		end)

		local function GetElements(ItemParent)
			local ElementFunction = {}
			function ElementFunction:AddLabel(Text)
				local LabelFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 30),
							BackgroundTransparency = 0.7,
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", Text, 15), {
									Size = UDim2.new(1, -12, 1, 0),
									Position = UDim2.new(0, 12, 0, 0),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
						}
					),
					"Second"
				)

				local LabelFunction = {}
				function LabelFunction:Set(ToChange)
					LabelFrame.Content.Text = ToChange
				end
				return LabelFunction
			end
			function ElementFunction:AddParagraph(Text, Content)
				Text = Text or "Text"
				Content = Content or "Content"

				local ParagraphFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 30),
							BackgroundTransparency = 0.7,
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", Text, 15), {
									Size = UDim2.new(1, -12, 0, 14),
									Position = UDim2.new(0, 12, 0, 10),
									Font = Enum.Font.GothamBold,
									Name = "Title",
								}),
								"Text"
							),
							AddThemeObject(
								SetProps(MakeElement("Label", "", 13), {
									Size = UDim2.new(1, -24, 0, 0),
									Position = UDim2.new(0, 12, 0, 26),
									Font = Enum.Font.GothamSemibold,
									Name = "Content",
									TextWrapped = true,
								}),
								"TextDark"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
						}
					),
					"Second"
				)

				AddConnection(ParagraphFrame.Content:GetPropertyChangedSignal("Text"), function()
					ParagraphFrame.Content.Size = UDim2.new(1, -24, 0, ParagraphFrame.Content.TextBounds.Y)
					ParagraphFrame.Size = UDim2.new(1, 0, 0, ParagraphFrame.Content.TextBounds.Y + 35)
				end)

				ParagraphFrame.Content.Text = Content

				local ParagraphFunction = {}
				function ParagraphFunction:Set(ToChange)
					ParagraphFrame.Content.Text = ToChange
				end
				return ParagraphFunction
			end
			function ElementFunction:AddButton(ButtonConfig)
				ButtonConfig = ButtonConfig or {}
				ButtonConfig.Name = ButtonConfig.Name or "Button"
				ButtonConfig.Callback = ButtonConfig.Callback or function() end
				ButtonConfig.Icon = ButtonConfig.Icon or "rbxassetid://3944703587"

				local Button = {}

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local ButtonFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 33),
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", ButtonConfig.Name, 15), {
									Size = UDim2.new(1, -12, 1, 0),
									Position = UDim2.new(0, 12, 0, 0),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(
								SetProps(MakeElement("Image", ButtonConfig.Icon), {
									Size = UDim2.new(0, 20, 0, 20),
									Position = UDim2.new(1, -30, 0, 7),
								}),
								"TextDark"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							Click,
						}
					),
					"Second"
				)

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(
						ButtonFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(
						ButtonFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second }
					):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(
						ButtonFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
					spawn(function()
						ButtonConfig.Callback()
					end)
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(
						ButtonFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6
							),
						}
					):Play()
				end)

				function Button:Set(ButtonText)
					ButtonFrame.Content.Text = ButtonText
				end

				return Button
			end
			function ElementFunction:AddToggle(ToggleConfig)
				ToggleConfig = ToggleConfig or {}
				ToggleConfig.Name = ToggleConfig.Name or "Toggle"
				ToggleConfig.Default = ToggleConfig.Default or false
				ToggleConfig.Callback = ToggleConfig.Callback or function() end
				ToggleConfig.Color = ToggleConfig.Color or Color3.fromRGB(9, 99, 195)
				ToggleConfig.Flag = ToggleConfig.Flag or nil
				ToggleConfig.Save = ToggleConfig.Save or false

				local Toggle = { Value = ToggleConfig.Default, Save = ToggleConfig.Save }

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local ToggleBox = SetChildren(
					SetProps(MakeElement("RoundFrame", ToggleConfig.Color, 0, 4), {
						Size = UDim2.new(0, 24, 0, 24),
						Position = UDim2.new(1, -24, 0.5, 0),
						AnchorPoint = Vector2.new(0.5, 0.5),
					}),
					{
						SetProps(MakeElement("Stroke"), {
							Color = ToggleConfig.Color,
							Name = "Stroke",
							Transparency = 0.5,
						}),
						SetProps(MakeElement("Image", "rbxassetid://3944680095"), {
							Size = UDim2.new(0, 20, 0, 20),
							AnchorPoint = Vector2.new(0.5, 0.5),
							Position = UDim2.new(0.5, 0, 0.5, 0),
							ImageColor3 = Color3.fromRGB(255, 255, 255),
							Name = "Ico",
						}),
					}
				)

				local ToggleFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 38),
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", ToggleConfig.Name, 15), {
									Size = UDim2.new(1, -12, 1, 0),
									Position = UDim2.new(0, 12, 0, 0),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							ToggleBox,
							Click,
						}
					),
					"Second"
				)

				function Toggle:Set(Value)
					Toggle.Value = Value
					TweenService:Create(
						ToggleBox,
						TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundColor3 = Toggle.Value and ToggleConfig.Color or OrionLib.Themes.Default.Divider }
					):Play()
					TweenService:Create(
						ToggleBox.Stroke,
						TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ Color = Toggle.Value and ToggleConfig.Color or OrionLib.Themes.Default.Stroke }
					):Play()
					TweenService:Create(
						ToggleBox.Ico,
						TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							ImageTransparency = Toggle.Value and 0 or 1,
							Size = Toggle.Value and UDim2.new(0, 20, 0, 20) or UDim2.new(0, 8, 0, 8),
						}
					):Play()

					if Toggle.Value then
						if OrionLib.AddStatus then OrionLib:AddStatus(ToggleConfig.Name) end
					else
						if OrionLib.RemoveStatus then OrionLib:RemoveStatus(ToggleConfig.Name) end
					end

					ToggleConfig.Callback(Toggle.Value)
				end

				Toggle:Set(Toggle.Value)

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(
						ToggleFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(
						ToggleFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second }
					):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(
						ToggleFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
					SaveCfg(game.GameId)
					Toggle:Set(not Toggle.Value)
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(
						ToggleFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6
							),
						}
					):Play()
				end)

				if ToggleConfig.Flag then
					OrionLib.Flags[ToggleConfig.Flag] = Toggle
				end
				return Toggle
			end
			function ElementFunction:AddSlider(SliderConfig)
				SliderConfig = SliderConfig or {}
				SliderConfig.Name = SliderConfig.Name or "Slider"
				SliderConfig.Min = SliderConfig.Min or 0
				SliderConfig.Max = SliderConfig.Max or 100
				SliderConfig.Increment = SliderConfig.Increment or 1
				SliderConfig.Default = SliderConfig.Default or 50
				SliderConfig.Callback = SliderConfig.Callback or function() end
				SliderConfig.ValueName = SliderConfig.ValueName or ""
				SliderConfig.Color = SliderConfig.Color or Color3.fromRGB(9, 149, 98)
				SliderConfig.Flag = SliderConfig.Flag or nil
				SliderConfig.Save = SliderConfig.Save or false

				local Slider = { Value = SliderConfig.Default, Save = SliderConfig.Save }
				local Dragging = false

				local SliderDrag = SetChildren(
					SetProps(MakeElement("RoundFrame", SliderConfig.Color, 0, 5), {
						Size = UDim2.new(0, 0, 1, 0),
						BackgroundTransparency = 0.3,
						ClipsDescendants = true,
					}),
					{
						AddThemeObject(
							SetProps(MakeElement("Label", "value", 13), {
								Size = UDim2.new(1, -12, 0, 14),
								Position = UDim2.new(0, 12, 0, 6),
								Font = Enum.Font.GothamBold,
								Name = "Value",
								TextTransparency = 0,
							}),
							"Text"
						),
					}
				)

				local SliderBar = SetChildren(
					SetProps(MakeElement("RoundFrame", SliderConfig.Color, 0, 5), {
						Size = UDim2.new(1, -24, 0, 26),
						Position = UDim2.new(0, 12, 0, 30),
						BackgroundTransparency = 0.9,
					}),
					{
						SetProps(MakeElement("Stroke"), {
							Color = SliderConfig.Color,
						}),
						AddThemeObject(
							SetProps(MakeElement("Label", "value", 13), {
								Size = UDim2.new(1, -12, 0, 14),
								Position = UDim2.new(0, 12, 0, 6),
								Font = Enum.Font.GothamBold,
								Name = "Value",
								TextTransparency = 0.8,
							}),
							"Text"
						),
						SliderDrag,
					}
				)

				local SliderFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
							Size = UDim2.new(1, 0, 0, 65),
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", SliderConfig.Name, 15), {
									Size = UDim2.new(1, -12, 0, 14),
									Position = UDim2.new(0, 12, 0, 10),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							SliderBar,
						}
					),
					"Second"
				)
				SliderBar.InputBegan:Connect(function(Input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						Dragging = true
						local SizeScale = math.clamp(
							(Input.Position.X - SliderBar.AbsolutePosition.X) / SliderBar.AbsoluteSize.X,
							0,
							1
						)
						Slider:Set(SliderConfig.Min + ((SliderConfig.Max - SliderConfig.Min) * SizeScale))
						SaveCfg(game.GameId)
					end
				end)
				SliderBar.InputEnded:Connect(function(Input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						Dragging = false
					end
				end)

				UserInputService.InputChanged:Connect(function(Input)
					if
						Dragging
						and (
							Input.UserInputType == Enum.UserInputType.MouseMovement
							or Input.UserInputType == Enum.UserInputType.Touch
						)
					then
						local SizeScale = math.clamp(
							(Input.Position.X - SliderBar.AbsolutePosition.X) / SliderBar.AbsoluteSize.X,
							0,
							1
						)
						Slider:Set(SliderConfig.Min + ((SliderConfig.Max - SliderConfig.Min) * SizeScale))
						SaveCfg(game.GameId)
					end
				end)

				function Slider:Set(Value)
					self.Value = math.clamp(Round(Value, SliderConfig.Increment), SliderConfig.Min, SliderConfig.Max)
					TweenService:Create(
						SliderDrag,
						TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{
							Size = UDim2.fromScale(
								(self.Value - SliderConfig.Min) / (SliderConfig.Max - SliderConfig.Min),
								1
							),
						}
					):Play()
					SliderBar.Value.Text = tostring(self.Value) .. " " .. SliderConfig.ValueName
					SliderDrag.Value.Text = tostring(self.Value) .. " " .. SliderConfig.ValueName
					SliderConfig.Callback(self.Value)
				end

				Slider:Set(Slider.Value)
				if SliderConfig.Flag then
					OrionLib.Flags[SliderConfig.Flag] = Slider
				end
				return Slider
			end
			function ElementFunction:AddDropdown(DropdownConfig)
				DropdownConfig = DropdownConfig or {}
				DropdownConfig.Name = DropdownConfig.Name or "Dropdown"
				DropdownConfig.Options = DropdownConfig.Options or {}
				DropdownConfig.Default = DropdownConfig.Default or ""
				DropdownConfig.Callback = DropdownConfig.Callback or function() end
				DropdownConfig.Flag = DropdownConfig.Flag or nil
				DropdownConfig.Save = DropdownConfig.Save or false

				local Dropdown = {
					Value = DropdownConfig.Default,
					Options = DropdownConfig.Options,
					Buttons = {},
					Toggled = false,
					Type = "Dropdown",
					Save = DropdownConfig.Save,
				}
				local MaxElements = 5

				if not table.find(Dropdown.Options, Dropdown.Value) then
					Dropdown.Value = "..."
				end

				local DropdownList = MakeElement("List")

				local DropdownContainer = AddThemeObject(
					SetProps(
						SetChildren(MakeElement("ScrollFrame", Color3.fromRGB(40, 40, 40), 4), {
							DropdownList,
						}),
						{
							Parent = ItemParent,
							Position = UDim2.new(0, 0, 0, 38),
							Size = UDim2.new(1, 0, 1, -38),
							ClipsDescendants = true,
						}
					),
					"Divider"
				)

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local DropdownFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 38),
							Parent = ItemParent,
							ClipsDescendants = true,
						}),
						{
							DropdownContainer,
							SetProps(
								SetChildren(MakeElement("TFrame"), {
									AddThemeObject(
										SetProps(MakeElement("Label", DropdownConfig.Name, 15), {
											Size = UDim2.new(1, -12, 1, 0),
											Position = UDim2.new(0, 12, 0, 0),
											Font = Enum.Font.GothamBold,
											Name = "Content",
										}),
										"Text"
									),
									AddThemeObject(
										SetProps(MakeElement("Image", "rbxassetid://7072706796"), {
											Size = UDim2.new(0, 20, 0, 20),
											AnchorPoint = Vector2.new(0, 0.5),
											Position = UDim2.new(1, -30, 0.5, 0),
											ImageColor3 = Color3.fromRGB(240, 240, 240),
											Name = "Ico",
										}),
										"TextDark"
									),
									AddThemeObject(
										SetProps(MakeElement("Label", "Selected", 13), {
											Size = UDim2.new(1, -40, 1, 0),
											Font = Enum.Font.Gotham,
											Name = "Selected",
											TextXAlignment = Enum.TextXAlignment.Right,
										}),
										"TextDark"
									),
									AddThemeObject(
										SetProps(MakeElement("Frame"), {
											Size = UDim2.new(1, 0, 0, 1),
											Position = UDim2.new(0, 0, 1, -1),
											Name = "Line",
											Visible = false,
										}),
										"Stroke"
									),
									Click,
								}),
								{
									Size = UDim2.new(1, 0, 0, 38),
									ClipsDescendants = true,
									Name = "F",
								}
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							MakeElement("Corner"),
						}
					),
					"Second"
				)

				AddConnection(DropdownList:GetPropertyChangedSignal("AbsoluteContentSize"), function()
					DropdownContainer.CanvasSize = UDim2.new(0, 0, 0, DropdownList.AbsoluteContentSize.Y)
				end)

				local function AddOptions(Options)
					for _, Option in pairs(Options) do
						local OptionBtn = AddThemeObject(
							SetProps(
								SetChildren(MakeElement("Button", Color3.fromRGB(40, 40, 40)), {
									MakeElement("Corner", 0, 6),
									AddThemeObject(
										SetProps(MakeElement("Label", Option, 13, 0.4), {
											Position = UDim2.new(0, 8, 0, 0),
											Size = UDim2.new(1, -8, 1, 0),
											Name = "Title",
										}),
										"Text"
									),
								}),
								{
									Parent = DropdownContainer,
									Size = UDim2.new(1, 0, 0, 28),
									BackgroundTransparency = 1,
									ClipsDescendants = true,
								}
							),
							"Divider"
						)

						AddConnection(OptionBtn.MouseButton1Click, function()
							Dropdown:Set(Option)
							SaveCfg(game.GameId)
						end)

						Dropdown.Buttons[Option] = OptionBtn
					end
				end

				function Dropdown:Refresh(Options, Delete)
					if Delete then
						for _, v in pairs(Dropdown.Buttons) do
							v:Destroy()
						end
						table.clear(Dropdown.Options)
						table.clear(Dropdown.Buttons)
					end
					Dropdown.Options = Options
					AddOptions(Dropdown.Options)
				end

				function Dropdown:Set(Value)
					if not table.find(Dropdown.Options, Value) then
						Dropdown.Value = "..."
						DropdownFrame.F.Selected.Text = Dropdown.Value
						for _, v in pairs(Dropdown.Buttons) do
							TweenService:Create(
								v,
								TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
								{ BackgroundTransparency = 1 }
							):Play()
							TweenService:Create(
								v.Title,
								TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
								{ TextTransparency = 0.4 }
							):Play()
						end
						return
					end

					Dropdown.Value = Value
					DropdownFrame.F.Selected.Text = Dropdown.Value

					for _, v in pairs(Dropdown.Buttons) do
						TweenService:Create(
							v,
							TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ BackgroundTransparency = 1 }
						):Play()
						TweenService:Create(
							v.Title,
							TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ TextTransparency = 0.4 }
						):Play()
					end
					TweenService:Create(
						Dropdown.Buttons[Value],
						TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ BackgroundTransparency = 0 }
					):Play()
					TweenService:Create(
						Dropdown.Buttons[Value].Title,
						TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ TextTransparency = 0 }
					):Play()
					return DropdownConfig.Callback(Dropdown.Value)
				end

				AddConnection(Click.MouseButton1Click, function()
					Dropdown.Toggled = not Dropdown.Toggled
					DropdownFrame.F.Line.Visible = Dropdown.Toggled
					TweenService:Create(
						DropdownFrame.F.Ico,
						TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Rotation = Dropdown.Toggled and 180 or 0 }
					):Play()
					if #Dropdown.Options > MaxElements then
						TweenService:Create(
							DropdownFrame,
							TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{
								Size = Dropdown.Toggled and UDim2.new(1, 0, 0, 38 + (MaxElements * 28))
									or UDim2.new(1, 0, 0, 38),
							}
						):Play()
					else
						TweenService
							:Create(
								DropdownFrame,
								TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
								{
									Size = Dropdown.Toggled
											and UDim2.new(1, 0, 0, DropdownList.AbsoluteContentSize.Y + 38)
										or UDim2.new(1, 0, 0, 38),
								}
							)
							:Play()
					end
				end)

				Dropdown:Refresh(Dropdown.Options, false)
				Dropdown:Set(Dropdown.Value)
				if DropdownConfig.Flag then
					OrionLib.Flags[DropdownConfig.Flag] = Dropdown
				end
				return Dropdown
			end
			function ElementFunction:AddBind(BindConfig)
				BindConfig.Name = BindConfig.Name or "Bind"
				BindConfig.Default = BindConfig.Default or Enum.KeyCode.Unknown
				BindConfig.Hold = BindConfig.Hold or false
				BindConfig.Callback = BindConfig.Callback or function() end
				BindConfig.Flag = BindConfig.Flag or nil
				BindConfig.Save = BindConfig.Save or false

				local Bind = { Value, Binding = false, Type = "Bind", Save = BindConfig.Save }
				local Holding = false

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local BindBox = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
							Size = UDim2.new(0, 24, 0, 24),
							Position = UDim2.new(1, -12, 0.5, 0),
							AnchorPoint = Vector2.new(1, 0.5),
						}),
						{
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							AddThemeObject(
								SetProps(MakeElement("Label", BindConfig.Name, 14), {
									Size = UDim2.new(1, 0, 1, 0),
									Font = Enum.Font.GothamBold,
									TextXAlignment = Enum.TextXAlignment.Center,
									Name = "Value",
								}),
								"Text"
							),
						}
					),
					"Main"
				)

				local BindFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 38),
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", BindConfig.Name, 15), {
									Size = UDim2.new(1, -12, 1, 0),
									Position = UDim2.new(0, 12, 0, 0),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							BindBox,
							Click,
						}
					),
					"Second"
				)

				AddConnection(BindBox.Value:GetPropertyChangedSignal("Text"), function()
					TweenService:Create(
						BindBox,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ Size = UDim2.new(0, BindBox.Value.TextBounds.X + 16, 0, 24) }
					):Play()
				end)

				AddConnection(Click.InputEnded, function(Input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						if Bind.Binding then
							return
						end
						Bind.Binding = true
						BindBox.Value.Text = ""
					end
				end)

				AddConnection(UserInputService.InputBegan, function(Input)
					if UserInputService:GetFocusedTextBox() then
						return
					end
					if
						(Input.KeyCode.Name == Bind.Value or Input.UserInputType.Name == Bind.Value)
						and not Bind.Binding
					then
						if BindConfig.Hold then
							Holding = true
							BindConfig.Callback(Holding)
						else
							BindConfig.Callback()
						end
					elseif Bind.Binding then
						local Key
						pcall(function()
							if not CheckKey(BlacklistedKeys, Input.KeyCode) then
								Key = Input.KeyCode
							end
						end)
						pcall(function()
							if CheckKey(WhitelistedMouse, Input.UserInputType) and not Key then
								Key = Input.UserInputType
							end
						end)
						Key = Key or Bind.Value
						Bind:Set(Key)
						SaveCfg(game.GameId)
					end
				end)

				AddConnection(UserInputService.InputEnded, function(Input)
					if Input.KeyCode.Name == Bind.Value or Input.UserInputType.Name == Bind.Value then
						if BindConfig.Hold and Holding then
							Holding = false
							BindConfig.Callback(Holding)
						end
					end
				end)

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(
						BindFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(
						BindFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second }
					):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(
						BindFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(
						BindFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6
							),
						}
					):Play()
				end)

				function Bind:Set(Key)
					Bind.Binding = false
					Bind.Value = Key or Bind.Value
					Bind.Value = Bind.Value.Name or Bind.Value
					BindBox.Value.Text = Bind.Value
				end

				Bind:Set(BindConfig.Default)
				if BindConfig.Flag then
					OrionLib.Flags[BindConfig.Flag] = Bind
				end
				return Bind
			end
			function ElementFunction:AddTextbox(TextboxConfig)
				TextboxConfig = TextboxConfig or {}
				TextboxConfig.Name = TextboxConfig.Name or "Textbox"
				TextboxConfig.Default = TextboxConfig.Default or ""
				TextboxConfig.TextDisappear = TextboxConfig.TextDisappear or false
				TextboxConfig.Callback = TextboxConfig.Callback or function() end

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local TextboxActual = AddThemeObject(
					Create("TextBox", {
						Size = UDim2.new(1, 0, 1, 0),
						BackgroundTransparency = 1,
						TextColor3 = Color3.fromRGB(255, 255, 255),
						PlaceholderColor3 = Color3.fromRGB(210, 210, 210),
						PlaceholderText = "点击输入",
						Font = Enum.Font.GothamSemibold,
						TextXAlignment = Enum.TextXAlignment.Center,
						TextSize = 14,
						ClearTextOnFocus = false,
					}),
					"Text"
				)

				local TextContainer = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
							Size = UDim2.new(0, 24, 0, 24),
							Position = UDim2.new(1, -12, 0.5, 0),
							AnchorPoint = Vector2.new(1, 0.5),
						}),
						{
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							TextboxActual,
						}
					),
					"Main"
				)

				local TextboxFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 38),
							Parent = ItemParent,
						}),
						{
							AddThemeObject(
								SetProps(MakeElement("Label", TextboxConfig.Name, 15), {
									Size = UDim2.new(1, -12, 1, 0),
									Position = UDim2.new(0, 12, 0, 0),
									Font = Enum.Font.GothamBold,
									Name = "Content",
								}),
								"Text"
							),
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
							TextContainer,
							Click,
						}
					),
					"Second"
				)

				AddConnection(TextboxActual:GetPropertyChangedSignal("Text"), function()
					TweenService:Create(
						TextContainer,
						TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ Size = UDim2.new(0, TextboxActual.TextBounds.X + 16, 0, 24) }
					):Play()
				end)

				AddConnection(TextboxActual.FocusLost, function()
					TextboxConfig.Callback(TextboxActual.Text)
					if TextboxConfig.TextDisappear then
						TextboxActual.Text = ""
					end
				end)

				TextboxActual.Text = TextboxConfig.Default

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(
						TextboxFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(
						TextboxFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second }
					):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(
						TextboxFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3
							),
						}
					):Play()
					TextboxActual:CaptureFocus()
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(
						TextboxFrame,
						TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{
							BackgroundColor3 = Color3.fromRGB(
								OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6,
								OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6
							),
						}
					):Play()
				end)
			end
			function ElementFunction:AddColorpicker(ColorpickerConfig)
				ColorpickerConfig = ColorpickerConfig or {}
				ColorpickerConfig.Name = ColorpickerConfig.Name or "Colorpicker"
				ColorpickerConfig.Default = ColorpickerConfig.Default or Color3.fromRGB(255, 255, 255)
				ColorpickerConfig.Callback = ColorpickerConfig.Callback or function() end
				ColorpickerConfig.Flag = ColorpickerConfig.Flag or nil
				ColorpickerConfig.Save = ColorpickerConfig.Save or false

				local ColorH, ColorS, ColorV = 1, 1, 1
				local Colorpicker = {
					Value = ColorpickerConfig.Default,
					Toggled = false,
					Type = "Colorpicker",
					Save = ColorpickerConfig.Save,
				}

				local ColorSelection = Create("ImageLabel", {
					Size = UDim2.new(0, 18, 0, 18),
					Position = UDim2.new(select(3, Color3.toHSV(Colorpicker.Value))),
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = "http://www.roblox.com/asset/?id=4805639000",
				})

				local HueSelection = Create("ImageLabel", {
					Size = UDim2.new(0, 18, 0, 18),
					Position = UDim2.new(0.5, 0, 1 - select(1, Color3.toHSV(Colorpicker.Value))),
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = "http://www.roblox.com/asset/?id=4805639000",
				})

				local Color = Create("ImageLabel", {
					Size = UDim2.new(1, -25, 1, 0),
					Visible = false,
					Image = "rbxassetid://4155801252",
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
					ColorSelection,
				})

				local Hue = Create("Frame", {
					Size = UDim2.new(0, 20, 1, 0),
					Position = UDim2.new(1, -20, 0, 0),
					Visible = false,
				}, {
					Create(
						"UIGradient",
						{
							Rotation = 270,
							Color = ColorSequence.new({
								ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 4)),
								ColorSequenceKeypoint.new(0.20, Color3.fromRGB(234, 255, 0)),
								ColorSequenceKeypoint.new(0.40, Color3.fromRGB(21, 255, 0)),
								ColorSequenceKeypoint.new(0.60, Color3.fromRGB(0, 255, 255)),
								ColorSequenceKeypoint.new(0.80, Color3.fromRGB(0, 17, 255)),
								ColorSequenceKeypoint.new(0.90, Color3.fromRGB(255, 0, 251)),
								ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 4)),
							}),
						}
					),
					Create("UICorner", { CornerRadius = UDim.new(0, 5) }),
					HueSelection,
				})

				local ColorpickerContainer = Create("Frame", {
					Position = UDim2.new(0, 0, 0, 32),
					Size = UDim2.new(1, 0, 1, -32),
					BackgroundTransparency = 1,
					ClipsDescendants = true,
				}, {
					Hue,
					Color,
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 35),
						PaddingRight = UDim.new(0, 35),
						PaddingBottom = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 17),
					}),
				})

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0),
				})

				local ColorpickerBox = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
							Size = UDim2.new(0, 24, 0, 24),
							Position = UDim2.new(1, -12, 0.5, 0),
							AnchorPoint = Vector2.new(1, 0.5),
						}),
						{
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
						}
					),
					"Main"
				)

				local ColorpickerFrame = AddThemeObject(
					SetChildren(
						SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
							Size = UDim2.new(1, 0, 0, 38),
							Parent = ItemParent,
						}),
						{
							SetProps(
								SetChildren(MakeElement("TFrame"), {
									AddThemeObject(
										SetProps(MakeElement("Label", ColorpickerConfig.Name, 15), {
											Size = UDim2.new(1, -12, 1, 0),
											Position = UDim2.new(0, 12, 0, 0),
											Font = Enum.Font.GothamBold,
											Name = "Content",
										}),
										"Text"
									),
									ColorpickerBox,
									Click,
									AddThemeObject(
										SetProps(MakeElement("Frame"), {
											Size = UDim2.new(1, 0, 0, 1),
											Position = UDim2.new(0, 0, 1, -1),
											Name = "Line",
											Visible = false,
										}),
										"Stroke"
									),
								}),
								{
									Size = UDim2.new(1, 0, 0, 38),
									ClipsDescendants = true,
									Name = "F",
								}
							),
							ColorpickerContainer,
							AddThemeObject(MakeElement("Stroke"), "Stroke"),
						}
					),
					"Second"
				)

				AddConnection(Click.MouseButton1Click, function()
					Colorpicker.Toggled = not Colorpicker.Toggled
					TweenService:Create(
						ColorpickerFrame,
						TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Size = Colorpicker.Toggled and UDim2.new(1, 0, 0, 148) or UDim2.new(1, 0, 0, 38) }
					):Play()
					Color.Visible = Colorpicker.Toggled
					Hue.Visible = Colorpicker.Toggled
					ColorpickerFrame.F.Line.Visible = Colorpicker.Toggled
				end)

				local function UpdateColorPicker()
					ColorpickerBox.BackgroundColor3 = Color3.fromHSV(ColorH, ColorS, ColorV)
					Color.BackgroundColor3 = Color3.fromHSV(ColorH, 1, 1)
					Colorpicker:Set(ColorpickerBox.BackgroundColor3)
					ColorpickerConfig.Callback(ColorpickerBox.BackgroundColor3)
					SaveCfg(game.GameId)
				end

				ColorH = 1
					- (
						math.clamp(HueSelection.AbsolutePosition.Y - Hue.AbsolutePosition.Y, 0, Hue.AbsoluteSize.Y)
						/ Hue.AbsoluteSize.Y
					)
				ColorS = (
					math.clamp(ColorSelection.AbsolutePosition.X - Color.AbsolutePosition.X, 0, Color.AbsoluteSize.X)
					/ Color.AbsoluteSize.X
				)
				ColorV = 1
					- (
						math.clamp(
							ColorSelection.AbsolutePosition.Y - Color.AbsolutePosition.Y,
							0,
							Color.AbsoluteSize.Y
						) / Color.AbsoluteSize.Y
					)

				AddConnection(Color.InputBegan, function(input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						if ColorInput then
							ColorInput:Disconnect()
						end
						ColorInput = AddConnection(RunService.RenderStepped, function()
							local ColorX = (
								math.clamp(Mouse.X - Color.AbsolutePosition.X, 0, Color.AbsoluteSize.X)
								/ Color.AbsoluteSize.X
							)
							local ColorY = (
								math.clamp(Mouse.Y - Color.AbsolutePosition.Y, 0, Color.AbsoluteSize.Y)
								/ Color.AbsoluteSize.Y
							)
							ColorSelection.Position = UDim2.new(ColorX, 0, ColorY, 0)
							ColorS = ColorX
							ColorV = 1 - ColorY
							UpdateColorPicker()
						end)
					end
				end)

				AddConnection(Color.InputEnded, function(input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						if ColorInput then
							ColorInput:Disconnect()
						end
					end
				end)

				AddConnection(Hue.InputBegan, function(input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						if HueInput then
							HueInput:Disconnect()
						end

						HueInput = AddConnection(RunService.RenderStepped, function()
							local HueY = (
								math.clamp(Mouse.Y - Hue.AbsolutePosition.Y, 0, Hue.AbsoluteSize.Y) / Hue.AbsoluteSize.Y
							)

							HueSelection.Position = UDim2.new(0.5, 0, HueY, 0)
							ColorH = 1 - HueY

							UpdateColorPicker()
						end)
					end
				end)

				AddConnection(Hue.InputEnded, function(input)
					if
						Input.UserInputType == Enum.UserInputType.MouseButton1
						or Input.UserInputType == Enum.UserInputType.Touch
					then
						if HueInput then
							HueInput:Disconnect()
						end
					end
				end)

				function Colorpicker:Set(Value)
					Colorpicker.Value = Value
					ColorpickerBox.BackgroundColor3 = Colorpicker.Value
					ColorpickerConfig.Callback(Colorpicker.Value)
				end

				Colorpicker:Set(Colorpicker.Value)
				if ColorpickerConfig.Flag then
					OrionLib.Flags[ColorpickerConfig.Flag] = Colorpicker
				end
				return Colorpicker
			end
			return ElementFunction
		end

		local ElementFunction = {}

		function ElementFunction:AddSection(SectionConfig)
			SectionConfig.Name = SectionConfig.Name or "Section"

			local SectionFrame = SetChildren(
				SetProps(MakeElement("TFrame"), {
					Size = UDim2.new(1, 0, 0, 26),
					Parent = Container,
				}),
				{
					AddThemeObject(
						SetProps(MakeElement("Label", SectionConfig.Name, 14), {
							Size = UDim2.new(1, -12, 0, 16),
							Position = UDim2.new(0, 0, 0, 3),
							Font = Enum.Font.GothamSemibold,
						}),
						"TextDark"
					),
					SetChildren(
						SetProps(MakeElement("TFrame"), {
							AnchorPoint = Vector2.new(0, 0),
							Size = UDim2.new(1, 0, 1, -24),
							Position = UDim2.new(0, 0, 0, 23),
							Name = "Holder",
						}),
						{
							MakeElement("List", 0, 6),
						}
					),
				}
			)

			AddConnection(SectionFrame.Holder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
				SectionFrame.Size = UDim2.new(1, 0, 0, SectionFrame.Holder.UIListLayout.AbsoluteContentSize.Y + 31)
				SectionFrame.Holder.Size = UDim2.new(1, 0, 0, SectionFrame.Holder.UIListLayout.AbsoluteContentSize.Y)
			end)

			local SectionFunction = {}
			for i, v in next, GetElements(SectionFrame.Holder) do
				SectionFunction[i] = v
			end
			return SectionFunction
		end

		for i, v in next, GetElements(Container) do
			ElementFunction[i] = v
		end

		if TabConfig.PremiumOnly then
			for i, v in next, ElementFunction do
				ElementFunction[i] = function() end
			end
			Container:FindFirstChild("UIListLayout"):Destroy()
			Container:FindFirstChild("UIPadding"):Destroy()
			SetChildren(
				SetProps(MakeElement("TFrame"), {
					Size = UDim2.new(1, 0, 1, 0),
					Parent = ItemParent,
				}),
				{
					AddThemeObject(
						SetProps(MakeElement("Image", "rbxassetid://3610239960"), {
							Size = UDim2.new(0, 18, 0, 18),
							Position = UDim2.new(0, 15, 0, 15),
							ImageTransparency = 0.4,
						}),
						"Text"
					),
					AddThemeObject(
						SetProps(MakeElement("Label", "Unauthorised Access", 14), {
							Size = UDim2.new(1, -38, 0, 14),
							Position = UDim2.new(0, 38, 0, 18),
							TextTransparency = 0.4,
						}),
						"Text"
					),
					AddThemeObject(
						SetProps(MakeElement("Image", "rbxassetid://4483345875"), {
							Size = UDim2.new(0, 56, 0, 56),
							Position = UDim2.new(0, 84, 0, 110),
						}),
						"Text"
					),
					AddThemeObject(
						SetProps(MakeElement("Label", "Premium Features", 14), {
							Size = UDim2.new(1, -150, 0, 14),
							Position = UDim2.new(0, 150, 0, 112),
							Font = Enum.Font.GothamBold,
						}),
						"Text"
					),
					AddThemeObject(
						SetProps(
							MakeElement(
								"Label",
								"This part of the script is locked to Sirius Premium users. Purchase Premium in the Discord server (discord.gg/sirius)",
								12
							),
							{
								Size = UDim2.new(1, -200, 0, 14),
								Position = UDim2.new(0, 150, 0, 138),
								TextWrapped = true,
								TextTransparency = 0.4,
							}
						),
						"Text"
					),
				}
			)
		end
		return ElementFunction
	end

	function TabFunction:MakeFloatingButton(Config)
		return MakeElement("MakeFloatingButton", Config)
	end

	return TabFunction
end

function OrionLib:Destroy()
	Orion:Destroy()
end

return OrionLib
