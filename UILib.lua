local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local UILib = {}

local WHITE = Color3.new(1, 1, 1)
local GUI_NAME = "CurvedLiquidGlassUI"

local function Create(class, props)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then inst[k] = v end
	end
	inst.Parent = props.Parent -- Parent dipasang terakhir
	return inst
end

local function Tween(inst, props, duration, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(duration or 0.3,
		style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function Corner(parent, radius)
	return Create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

local function IsPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- Teks selalu di atas lapisan kaca, jadi tidak pucat ketutup overlay
local function Label(parent, text, size, props)
	local label = Create("TextLabel", {
		Parent = parent, Text = text, TextSize = size, Font = Enum.Font.GothamBold,
		TextColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		TextStrokeColor3 = Color3.fromRGB(10, 14, 24), TextStrokeTransparency = 0.75, ZIndex = 5
	})
	for k, v in pairs(props or {}) do label[k] = v end
	return label
end

-- === MATERIAL LIQUID GLASS ===
local function ApplyGlass(frame, radius, tint, transparency, accent, accent2)
	frame.BackgroundColor3 = tint
	frame.BackgroundTransparency = transparency
	frame.BorderSizePixel = 0
	local corners = { Corner(frame, radius) }

	-- Rim pelangi: terang di sudut, redup di tengah
	local rim = Create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE,
		Thickness = 1.4, Parent = frame
	})
	local rimGrad = Create("UIGradient", {
		Rotation = 45, Parent = rim,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.3, accent),
			ColorSequenceKeypoint.new(0.7, accent2),
			ColorSequenceKeypoint.new(1, WHITE)
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.35, 0.7),
			NumberSequenceKeypoint.new(0.65, 0.75), NumberSequenceKeypoint.new(1, 0.15)
		})
	})

	local function Layer(name, rotation, keypoints)
		local layer = Create("Frame", {
			Name = name, Parent = frame, Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 1
		})
		table.insert(corners, Corner(layer, radius))
		return Create("UIGradient", {
			Rotation = rotation, Parent = layer,
			Transparency = NumberSequence.new(keypoints)
		})
	end

	-- Pantulan di bibir atas dan bawah (efek melengkung)
	Layer("Curve", 90, {
		NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.22, 0.97),
		NumberSequenceKeypoint.new(0.8, 1), NumberSequenceKeypoint.new(1, 0.9)
	})
	-- Kilauan cairan yang lebar dan lembut
	local sheen = Layer("Sheen", 25, {
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.98),
		NumberSequenceKeypoint.new(0.5, 0.89), NumberSequenceKeypoint.new(0.7, 0.98),
		NumberSequenceKeypoint.new(1, 1)
	})

	return { Sheen = sheen, Rim = rimGrad, Stroke = rim, Corners = corners }
end

function UILib:CreateWindow(config)
	config = config or {}
	local title = config.Title or "Liquid Glass"
	local subtitle = config.Subtitle or "Liquid Glass UI"
	local accent = config.Accent or Color3.fromRGB(110, 200, 255)
	local accent2 = config.Accent2 or Color3.fromRGB(185, 140, 255)
	local tint = config.Tint or Color3.fromRGB(28, 34, 54)
	local glassAlpha = config.Transparency or 0.24

	local function Glass(frame, radius, color, alpha)
		return ApplyGlass(frame, radius, color or WHITE, alpha or 0.92, accent, accent2)
	end

	local ScreenGui = Create("ScreenGui", {
		Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50
	})

	-- gethui / CoreGui kalau bisa, kalau tidak PlayerGui
	local ok = pcall(function()
		local parent = (gethui and gethui()) or game:GetService("CoreGui")
		local old = parent:FindFirstChild(GUI_NAME)
		if old then old:Destroy() end
		ScreenGui.Parent = parent
	end)
	if not ok then
		local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		local old = playerGui:FindFirstChild(GUI_NAME)
		if old then old:Destroy() end
		ScreenGui.Parent = playerGui
	end

	local connections = {}
	local function Connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local blur
	if config.Blur then
		blur = Create("BlurEffect", { Name = GUI_NAME .. "Blur", Size = 0, Parent = Lighting })
		Tween(blur, { Size = 12 }, 0.4)
	end

	-- Skala otomatis untuk layar kecil (HP)
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local baseScale = math.clamp(math.min(viewport.X / 600, viewport.Y / 400), 0.6, 1)

	local fullSize = UDim2.new(0, 540, 0, 350)
	local pillSize = UDim2.new(0, 180, 0, 36)
	local pillPos = UDim2.new(0.5, 0, 0, 8)

	local Holder = Create("Frame", {
		Parent = ScreenGui, Size = fullSize, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, -175 * baseScale), BackgroundTransparency = 1
	})
	local Scale = Create("UIScale", { Scale = baseScale * 0.85, Parent = Holder })
	Tween(Scale, { Scale = baseScale }, 0.45, Enum.EasingStyle.Back)

	-- Glow lembut di luar jendela (tanpa asset gambar)
	local morphCorners = {}
	for i = 1, 4 do
		local glow = Create("Frame", {
			Parent = Holder, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 1
		})
		table.insert(morphCorners, Corner(glow, 24))
		Create("UIStroke", {
			Parent = glow, Color = Color3.fromRGB(0, 0, 0),
			Thickness = i * 3, Transparency = 0.86 + i * 0.025
		})
	end

	local Main = Create("Frame", {
		Parent = Holder, Size = UDim2.new(1, 0, 1, 0), ClipsDescendants = true,
		Active = true, ZIndex = 2
	})
	local MainFX = Glass(Main, 24, tint, glassAlpha)
	for _, c in ipairs(MainFX.Corners) do table.insert(morphCorners, c) end

	local Body = Create("Frame", {
		Parent = Main, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 3
	})
	local Topbar = Create("Frame", {
		Parent = Body, Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Active = true
	})

	local Dot = Create("Frame", {
		Parent = Topbar, Size = UDim2.new(0, 10, 0, 10), Position = UDim2.new(0, 20, 0.5, -5),
		BackgroundColor3 = accent, BorderSizePixel = 0
	})
	Corner(Dot, 5)
	Label(Topbar, title, 16, { Size = UDim2.new(1, -140, 0, 18), Position = UDim2.new(0, 40, 0, 10) })
	Label(Topbar, subtitle, 11, {
		Size = UDim2.new(1, -140, 0, 14), Position = UDim2.new(0, 40, 0, 29),
		Font = Enum.Font.GothamMedium, TextTransparency = 0.4
	})

	local function TopButton(text, offset)
		local btn = Create("TextButton", {
			Parent = Topbar, Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, offset, 0.5, -15),
			Text = "", AutoButtonColor = false
		})
		Glass(btn, 15)
		Label(btn, text, 15, { TextXAlignment = Enum.TextXAlignment.Center })
		btn.MouseEnter:Connect(function() Tween(btn, { BackgroundTransparency = 0.78 }, 0.2) end)
		btn.MouseLeave:Connect(function() Tween(btn, { BackgroundTransparency = 0.92 }, 0.2) end)
		return btn
	end
	local MinBtn = TopButton("–", -80)
	local CloseBtn = TopButton("×", -42)

	Create("Frame", {
		Parent = Body, Size = UDim2.new(1, -32, 0, 1), Position = UDim2.new(0, 16, 0, 52),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, BorderSizePixel = 0
	})

	local function Scroller(parent, props, gap)
		local s = Create("ScrollingFrame", {
			Parent = parent, BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 0
		})
		for k, v in pairs(props) do s[k] = v end
		Create("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = s })
		Create("UIPadding", {
			Parent = s, PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3),
			PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8)
		})
		return s
	end

	local Sidebar = Scroller(Body, { Size = UDim2.new(0, 140, 1, -68), Position = UDim2.new(0, 11, 0, 60) }, 6)
	local ContentHolder = Create("Frame", {
		Parent = Body, Size = UDim2.new(1, -168, 1, -68), Position = UDim2.new(0, 156, 0, 60),
		BackgroundTransparency = 1
	})

	local PillClickArea = Create("TextButton", {
		Parent = Main, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Text = "", Visible = false, ZIndex = 10
	})
	local PillTitle = Label(PillClickArea, title, 13, { TextXAlignment = Enum.TextXAlignment.Center })

	-- === MINIMIZE & RESTORE ===
	local minimized, animating, savedPos = false, false, Holder.Position

	local function Morph(size, pos, radius)
		animating = true
		for _, c in ipairs(morphCorners) do
			Tween(c, { CornerRadius = UDim.new(0, radius) }, 0.4)
		end
		Tween(Holder, { Size = size, Position = pos }, 0.42).Completed:Wait()
		animating = false
	end

	MinBtn.MouseButton1Click:Connect(function()
		if animating or minimized then return end
		minimized = true
		savedPos = Holder.Position
		Body.Visible = false
		if blur then Tween(blur, { Size = 0 }) end
		PillTitle.TextTransparency = 1
		PillClickArea.Visible = true
		Tween(PillTitle, { TextTransparency = 0 }, 0.4)
		Morph(pillSize, pillPos, 18)
	end)

	PillClickArea.MouseButton1Click:Connect(function()
		if animating or not minimized then return end
		PillClickArea.Visible = false
		if blur then Tween(blur, { Size = 12 }) end
		Morph(fullSize, savedPos, 24)
		Body.Visible = true
		minimized = false
	end)

	-- === DRAG + FISIKA CAIRAN ===
	local dragInput, dragStart, startPos, lastPos
	local target, current = Vector2.new(), Vector2.new()
	local elapsed = 0

	Connect(Topbar.InputBegan, function(input)
		if minimized or animating or not IsPress(input) then return end
		dragInput, dragStart, lastPos, startPos = input, input.Position, input.Position, Holder.Position
	end)
	Connect(UserInputService.InputChanged, function(input)
		if not dragInput then return end
		local isMouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if not (isMouse or input == dragInput) then return end
		local delta = input.Position - dragStart
		local velocity = input.Position - lastPos
		lastPos = input.Position
		Holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		target = Vector2.new(
			math.clamp(-velocity.X * 0.015, -0.4, 0.4),
			math.clamp(-velocity.Y * 0.015, -0.4, 0.4))
	end)
	Connect(UserInputService.InputEnded, function(input)
		if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragInput = nil
		end
	end)
	Connect(RunService.RenderStepped, function(dt)
		elapsed = elapsed + dt
		current = current:Lerp(target, math.clamp(dt * 10, 0, 1))
		target = target:Lerp(Vector2.new(), math.clamp(dt * 6, 0, 1))
		-- kilauan "bernapas" pelan walau jendela diam
		MainFX.Sheen.Offset = current + Vector2.new(math.sin(elapsed * 0.6) * 0.25, 0)
		MainFX.Rim.Rotation = (45 + elapsed * 18) % 360
	end)

	local closeHandlers = {}

	ScreenGui.Destroying:Connect(function()
		-- matikan semua fitur dulu (toggle OFF + OnClose)
		for _, fn in ipairs(closeHandlers) do task.spawn(fn) end
		for _, c in ipairs(connections) do c:Disconnect() end
		if blur then blur:Destroy() end
	end)

	-- === NOTIFIKASI ===
	local NotifArea = Create("Frame", {
		Parent = ScreenGui, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 250, 1, -32), BackgroundTransparency = 1
	})
	Create("UIListLayout", {
		Parent = NotifArea, Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder
	})

	local Window = { Tabs = {} }

	function Window:Notify(heading, message, duration)
		local slot = Create("Frame", {
			Parent = NotifArea, Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1
		})
		local card = Create("Frame", {
			Parent = slot, Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(1.2, 0, 0, 0),
			ClipsDescendants = true
		})
		Glass(card, 16, tint, 0.15)
		Label(card, heading, 13, { Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 14, 0, 11) })
		Label(card, message, 12, {
			Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 14, 0, 31),
			Font = Enum.Font.GothamMedium, TextTransparency = 0.25
		})
		Tween(card, { Position = UDim2.new() }, 0.4)
		task.delay(duration or 3, function()
			if not slot.Parent then return end
			Tween(card, { Position = UDim2.new(1.2, 0, 0, 0) }, 0.35).Completed:Wait()
			slot:Destroy()
		end)
	end

	-- daftarkan kode yang harus jalan saat UI ditutup
	function Window:OnClose(fn)
		table.insert(closeHandlers, fn)
	end

	function Window:Destroy()
		Tween(Scale, { Scale = 0 }, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
		ScreenGui:Destroy()
	end

	CloseBtn.MouseButton1Click:Connect(function() Window:Destroy() end)

	function Window:AddTab(tabName)
		local TabBtn = Create("TextButton", {
			Parent = Sidebar, Size = UDim2.new(1, 0, 0, 36), Text = "", AutoButtonColor = false,
			BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0
		})
		Corner(TabBtn, 12)
		local Bar = Create("Frame", {
			Parent = TabBtn, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0),
			Size = UDim2.new(0, 3, 0, 0), BackgroundColor3 = accent, BorderSizePixel = 0
		})
		Corner(Bar, 2)
		local TabLabel = Label(TabBtn, tabName, 13, {
			Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 18, 0, 0), TextTransparency = 0.4
		})
		local Page = Scroller(ContentHolder, {
			Size = UDim2.new(1, 0, 1, 0), Visible = false, ScrollBarThickness = 2,
			ScrollBarImageColor3 = accent
		}, 8)

		local tab = { Button = TabBtn, Page = Page, Bar = Bar, Label = TabLabel }
		local function Select()
			for _, t in ipairs(Window.Tabs) do
				t.Page.Visible = false
				Tween(t.Button, { BackgroundTransparency = 1 })
				Tween(t.Bar, { Size = UDim2.new(0, 3, 0, 0) })
				Tween(t.Label, { TextTransparency = 0.4 })
			end
			Page.Visible = true
			Page.Position = UDim2.new(0, 0, 0, 12)
			Tween(Page, { Position = UDim2.new() }, 0.35)
			Tween(TabBtn, { BackgroundTransparency = 0.88 })
			Tween(Bar, { Size = UDim2.new(0, 3, 0, 18) }, 0.35, Enum.EasingStyle.Back)
			Tween(TabLabel, { TextTransparency = 0 })
		end
		TabBtn.MouseButton1Click:Connect(Select)
		table.insert(Window.Tabs, tab)
		if #Window.Tabs == 1 then Select() end

		local Elements = {}
		local order = 0

		-- Kartu kaca dasar untuk semua elemen, lengkap dengan hover
		local function Card(height)
			order = order + 1
			local card = Create("TextButton", {
				Parent = Page, Size = UDim2.new(1, 0, 0, height), Text = "",
				AutoButtonColor = false, LayoutOrder = order
			})
			local fx = Glass(card, 14)
			card.MouseEnter:Connect(function()
				Tween(card, { BackgroundTransparency = 0.85 }, 0.2)
				Tween(fx.Sheen, { Offset = Vector2.new(0.25, 0) }, 0.45)
			end)
			card.MouseLeave:Connect(function()
				Tween(card, { BackgroundTransparency = 0.92 }, 0.2)
				Tween(fx.Sheen, { Offset = Vector2.new() }, 0.45)
			end)
			return card, fx
		end

		function Elements:AddSection(text)
			order = order + 1
			Label(Page, string.upper(text), 11, {
				Size = UDim2.new(1, 0, 0, 20), TextColor3 = accent, LayoutOrder = order
			})
		end

		function Elements:AddButton(text, callback)
			local card = Card(40)
			local press = Create("UIScale", { Parent = card })
			Label(card, text, 13, { Size = UDim2.new(1, -44, 1, 0), Position = UDim2.new(0, 14, 0, 0) })
			Label(card, "›", 20, {
				Size = UDim2.new(0, 16, 1, 0), Position = UDim2.new(1, -28, 0, -1), TextColor3 = accent
			})
			card.MouseButton1Click:Connect(function()
				Tween(press, { Scale = 0.96 }, 0.08).Completed:Wait()
				Tween(press, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
				if callback then task.spawn(callback) end
			end)
		end

		function Elements:AddToggle(text, default, callback)
			local state = default == true
			local card = Card(40)
			Label(card, text, 13, { Size = UDim2.new(1, -76, 1, 0), Position = UDim2.new(0, 14, 0, 0) })
			local track = Create("Frame", {
				Parent = card, Size = UDim2.new(0, 42, 0, 22), Position = UDim2.new(1, -54, 0.5, -11),
				BorderSizePixel = 0, ZIndex = 4
			})
			Corner(track, 11)
			local knob = Create("Frame", {
				Parent = track, Size = UDim2.new(0, 18, 0, 18), BackgroundColor3 = WHITE, BorderSizePixel = 0
			})
			Corner(knob, 9)
			local function Render()
				Tween(track, {
					BackgroundColor3 = state and accent or WHITE,
					BackgroundTransparency = state and 0.1 or 0.8
				}, 0.25)
				Tween(knob, { Position = UDim2.new(0, state and 22 or 2, 0, 2) }, 0.3, Enum.EasingStyle.Back)
			end
			Render()
			Window:OnClose(function()
				if state then
					state = false
					if callback then callback(false) end
				end
			end)
			card.MouseButton1Click:Connect(function()
				state = not state
				Render()
				if callback then task.spawn(callback, state) end
			end)
		end

		function Elements:AddSlider(text, min, max, default, callback)
			local value = math.clamp(default or min, min, max)
			local card = Card(54)
			Label(card, text, 13, { Size = UDim2.new(1, -80, 0, 18), Position = UDim2.new(0, 14, 0, 9) })
			local number = Label(card, tostring(value), 13, {
				Size = UDim2.new(0, 52, 0, 18), Position = UDim2.new(1, -66, 0, 9),
				TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = accent
			})
			local track = Create("Frame", {
				Parent = card, Size = UDim2.new(1, -28, 0, 6), Position = UDim2.new(0, 14, 0, 37),
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 4
			})
			Corner(track, 3)
			local ratio = max > min and (value - min) / (max - min) or 0
			local fill = Create("Frame", {
				Parent = track, Size = UDim2.new(ratio, 0, 1, 0), BackgroundColor3 = accent, BorderSizePixel = 0
			})
			Corner(fill, 3)

			local active
			local function Update(x)
				local r = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
				local new = math.floor(min + (max - min) * r + 0.5)
				fill.Size = UDim2.new(r, 0, 1, 0)
				number.Text = tostring(new)
				if new ~= value then
					value = new
					if callback then task.spawn(callback, value) end
				end
			end
			card.InputBegan:Connect(function(input)
				if not IsPress(input) then return end
				active = input
				Page.ScrollingEnabled = false
				Update(input.Position.X)
			end)
			Connect(UserInputService.InputChanged, function(input)
				if active and (input == active or input.UserInputType == Enum.UserInputType.MouseMovement) then
					Update(input.Position.X)
				end
			end)
			Connect(UserInputService.InputEnded, function(input)
				if active and (input == active or input.UserInputType == Enum.UserInputType.MouseButton1) then
					active = nil
					Page.ScrollingEnabled = true
				end
			end)
		end

		return Elements
	end

	return Window
end

return UILib
