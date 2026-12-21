--!strict
-- Gedeelde Folk Stud-bouwstenen voor eigen schermen (zelfde regels als de kit en de HUD):
-- felle verlopen, dikke zwarte rand, noppen op wat je kan indrukken, tekst met 3.7 Bevel-rand,
-- iconen als sticker met zwarte rand + schaduw, knoppen schalen vanuit hun midden.
-- window() maakt dezelfde structuur als de kit (Root/Fit, Stage/Pop), zodat FolkStudUI.show werkt.

local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local UiBits = {}

UiBits.FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
UiBits.STUD = "rbxassetid://3014551673"
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local hex = Color3.fromHex
UiBits.PAL = {
	gold = { hex("FFC800"), hex("FF8A00"), hex("A3530C") },
	pink = { hex("FF2BD6"), hex("A800FF"), hex("6A00B8") },
	green = { hex("A8FF00"), hex("2BE000"), hex("129E00") },
	blue = { hex("2FD0FF"), hex("0A9CF0"), hex("0564AF") },
	lime = { hex("8CFF00"), hex("12E600"), hex("00A81A") },
	purple = { hex("CC00FF"), hex("8A00F0"), hex("5E00B0") },
	red = { hex("FF1F2A"), hex("D8000F"), hex("9E0008") },
	orange = { hex("FFA200"), hex("D96A00"), hex("8F4600") },
}

function UiBits.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end
local new = UiBits.new

function UiBits.corner(o: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

function UiBits.outline(o: Instance, t: number?)
	return new(
		"UIStroke",
		{ Name = "Outline", Thickness = t or 4, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		o
	)
end

function UiBits.studs(o: Instance, r: number, tr: number?, tile: number?)
	local s = new("ImageLabel", {
		Name = "Studs",
		BackgroundTransparency = 1,
		Image = UiBits.STUD,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(tile or 48, tile or 48),
		ImageTransparency = tr or 0.65,
		Size = UDim2.fromScale(1, 1),
		ZIndex = (o :: any).ZIndex,
	}, o)
	UiBits.corner(s, r)
end

function UiBits.label(parent: Instance, text: string, size: number, pos: UDim2, z: number, color: Color3?): TextLabel
	local l = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		FontFace = UiBits.FONT,
		Text = text,
		TextSize = size,
		TextColor3 = color or WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(0, size * 1.3),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = z,
	}, parent)
	new("UIStroke", { Name = "UIStroke", Thickness = 3.7, Color = BLACK, LineJoinMode = Enum.LineJoinMode.Bevel }, l)
	return l
end

-- Tekst die niet past wordt kleiner gezet (met een UIScale, zodat andere code TextSize vrij mag zetten).
-- width() geeft de ruimte die er is; 0 = niet passen.
function UiBits.fit(l: TextLabel, width: () -> number)
	local scale = new("UIScale", { Name = "FitScale" }, l)
	local function apply()
		local avail = width()
		if l.Text == "" or avail <= 0 then
			scale.Scale = 1
			return
		end
		local params = Instance.new("GetTextBoundsParams")
		params.Text, params.Font, params.Size, params.Width = l.Text, l.FontFace, l.TextSize, 4000
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
		if ok then
			scale.Scale = math.clamp(avail / math.max(bounds.X, 1), 0.4, 1)
		end
	end
	local function queue()
		task.spawn(apply)
	end
	l:GetPropertyChangedSignal("Text"):Connect(queue)
	l:GetPropertyChangedSignal("TextSize"):Connect(queue)
	queue()
	return queue
end

function UiBits.sticker(parent: Instance, image: string, size: number, pos: UDim2, z: number): Frame
	local h = new(
		"Frame",
		{ Name = "Icon", BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(0, 0), ZIndex = z },
		parent
	)
	for _, d in { { 0, 5, 0.5 }, { -3, 0, 0 }, { 3, 0, 0 }, { 0, -3, 0 }, { 0, 3, 0 } } do
		new("ImageLabel", {
			Name = "Ink",
			BackgroundTransparency = 1,
			Image = image,
			ImageColor3 = BLACK,
			ImageTransparency = d[3],
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(d[1], d[2]),
			Size = UDim2.fromOffset(size, size),
			ZIndex = z,
		}, h)
	end
	new("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, h)
	return h
end

-- Kaart (niet indrukbaar): verloop, rand, noppen, geen lip-animatie.
function UiBits.card(parent: Instance, name: string, pos: UDim2, size: UDim2, pal: { Color3 }, z: number): Frame
	local f = new("Frame", { Name = name, Position = pos, Size = size, BackgroundColor3 = pal[3], ZIndex = z }, parent)
	UiBits.corner(f, 14)
	UiBits.outline(f)
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = WHITE, ZIndex = z }, f)
	UiBits.corner(face, 13)
	new("UIGradient", { Name = "Grad", Rotation = 90, Color = ColorSequence.new(pal[1], pal[2]) }, face)
	UiBits.studs(face, 13, 0.72)
	return f
end

function UiBits.setCardColor(f: Frame, pal: { Color3 })
	f.BackgroundColor3 = pal[3]
	local g = f:FindFirstChild("Face") and (f :: any).Face:FindFirstChild("Grad")
	if g then
		g.Color = ColorSequence.new(pal[1], pal[2])
	end
end

-- Indrukbare knop. text/icon optioneel. Geeft de knop; .Label is de tekst (als er tekst is).
function UiBits.button(
	parent: Instance,
	name: string,
	pos: UDim2,
	w: number,
	h: number,
	pal: { Color3 },
	icon: string?,
	text: string?,
	textSize: number?
): TextButton
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = pal[3],
		ZIndex = 5,
	}, parent)
	UiBits.corner(b, 14)
	UiBits.outline(b)
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundColor3 = WHITE, ZIndex = 5 }, b)
	UiBits.corner(face, 13)
	new("UIGradient", { Name = "Grad", Rotation = 90, Color = ColorSequence.new(pal[1], pal[2]) }, face)
	UiBits.studs(face, 13)
	if icon then
		UiBits.sticker(
			b,
			icon,
			if text then h * 0.62 else h * 0.76,
			UDim2.fromOffset(if text then h * 0.45 else w / 2, h * 0.46),
			6
		)
	end
	if text then
		UiBits.label(
			b,
			text,
			textSize or math.floor(h * 0.42),
			UDim2.fromOffset(if icon then w / 2 + h * 0.25 else w / 2, h * 0.45),
			7
		)
	end
	local sc = new("UIScale", { Name = "Pop" }, b)
	local function to(v: number, t: number)
		TweenService:Create(sc, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.06, 0.18)
	end)
	b.MouseLeave:Connect(function()
		to(1, 0.18)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.93, 0.07)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.06, 0.18)
	end)
	return b
end

function UiBits.setButtonColor(b: TextButton, pal: { Color3 })
	b.BackgroundColor3 = pal[3]
	local g = (b :: any).Face:FindFirstChild("Grad")
	if g then
		g.Color = ColorSequence.new(pal[1], pal[2])
	end
end

-- Venster in kit-structuur: ScreenGui > Root (Fit) > Stage (Pop) > Window. Titel op de bovenrand,
-- icoon over de hoek, rode X zonder noppen. Start dicht.
function UiBits.window(
	parent: Instance,
	name: string,
	w: number,
	h: number,
	title: string,
	icon: string
): (ScreenGui, Frame, TextButton)
	local gui = new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, parent)
	local root = new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
	}, gui)
	local fit = new("UIScale", { Name = "Fit" }, root)
	local stage = new("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, root)
	new("UIScale", { Name = "Pop" }, stage)
	local shadow = new("Frame", {
		Name = "WindowShadow",
		Position = UDim2.fromOffset(-2, 8),
		Size = UDim2.fromOffset(w + 4, h),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.55,
		ZIndex = 1,
	}, stage)
	UiBits.corner(shadow, 16)
	local win =
		new("Frame", { Name = "Window", Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, ZIndex = 2 }, stage)
	UiBits.corner(win, 14)
	UiBits.outline(win)
	UiBits.studs(win, 12, 0.8, 50)
	UiBits.sticker(stage, icon, 84, UDim2.fromOffset(22, -2), 9)
	local t = UiBits.label(stage, title, 46, UDim2.fromOffset(66, -2), 9)
	t.AnchorPoint = Vector2.new(0, 0.5)
	local close = UiBits.button(stage, "Close", UDim2.fromOffset(w - 10, -4), 64, 68, UiBits.PAL.red, nil, "X", 52)
	close:FindFirstChild("Face"):FindFirstChild("Studs"):Destroy() -- geen noppen op de X
	local function refit()
		local v = gui.AbsoluteSize
		if v.Y > 10 then
			fit.Scale = math.min(1, (v.Y - 60) / (h + 80), (v.X - 20) / (w + 80))
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	return gui, win, close
end

-- ===================== stijl v2 (assets/ui/mockups/v2) =====================
-- Glanzende "snoep"-knop: zwarte rand, donkere lip onder, verloop, wit hoogtelicht op de bovenhelft.
-- radius = hoek (h/2 = capsule). Icoon mag links uit de knop steken (iconOut).
UiBits.PAL.red2 = { hex("FF5A4A"), hex("E0102A"), hex("8E0018") }
UiBits.PAL.violet = { hex("B76BFF"), hex("7A2BE0"), hex("4A1290") }
UiBits.PAL.tangerine = { hex("FFB03A"), hex("FF7A00"), hex("A84400") }
UiBits.PAL.sky = { hex("4FC8FF"), hex("1E7BFF"), hex("0C47A8") }
UiBits.PAL.sun = { hex("FFE14A"), hex("FFB000"), hex("A86A00") }
UiBits.PAL.mint = { hex("7DFF6A"), hex("19C93A"), hex("0A7A22") }
UiBits.DARK = hex("2A2340")

function UiBits.gloss(
	parent: Instance,
	name: string,
	pos: UDim2,
	w: number,
	h: number,
	pal: { Color3 },
	radius: number?,
	text: string?,
	textSize: number?,
	icon: string?,
	iconSize: number?,
	iconOut: boolean?
): TextButton
	local r = radius or math.floor(h / 2)
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = pal[3],
		ZIndex = 5,
	}, parent)
	UiBits.corner(b, r)
	new(
		"UIStroke",
		{ Name = "Outline", Thickness = 3.5, Color = hex("1A1226"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		b
	)
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundColor3 = WHITE, ZIndex = 5 }, b)
	UiBits.corner(face, r)
	new("UIGradient", { Name = "Grad", Rotation = 90, Color = ColorSequence.new(pal[1], pal[2]) }, face)
	-- hoogtelicht: witte band bovenaan die naar onder vervaagt
	local shine = new("Frame", {
		Name = "Shine",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 0.45, 0),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		ZIndex = 5,
	}, face)
	UiBits.corner(shine, math.max(4, r - 4))
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	}, shine)
	local textX = w / 2
	if icon then
		local is = iconSize or h * 1.15
		local ix = if iconOut then is * 0.38 else h * 0.55
		UiBits.sticker(b, icon, is, UDim2.fromOffset(ix, h * 0.44), 7)
		textX = if text then w / 2 + (if iconOut then is * 0.28 else h * 0.3) else w / 2
	end
	if text then
		local l = UiBits.label(b, text, textSize or math.floor(h * 0.46), UDim2.fromOffset(textX, h * 0.44), 8)
		-- vierkante tegels hebben het icoon boven de tekst: dan gaat er geen breedte af
		local iconRoom = if icon and w > h * 1.3
			then (if iconOut then (iconSize or h * 1.15) * 0.45 else h * 0.95)
			else 0
		local refit = UiBits.fit(l, function()
			local square = b.Size.X.Offset <= b.Size.Y.Offset * 1.3
			return b.Size.X.Offset - (if square then 8 else 26 + iconRoom)
		end)
		b:GetPropertyChangedSignal("Size"):Connect(refit)
	end
	local sc = new("UIScale", { Name = "Pop" }, b)
	local function to(v: number, t: number)
		TweenService:Create(sc, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.06, 0.18)
	end)
	b.MouseLeave:Connect(function()
		to(1, 0.18)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.92, 0.07)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.06, 0.18)
	end)
	return b
end

function UiBits.setGloss(b: TextButton, pal: { Color3 })
	b.BackgroundColor3 = pal[3]
	local g = (b :: any).Face:FindFirstChild("Grad")
	if g then
		g.Color = ColorSequence.new(pal[1], pal[2])
	end
end

-- Donker paneel (zoals in de mockups): half doorzichtig donkerpaars met donkere rand.
function UiBits.dark(parent: Instance, name: string, pos: UDim2, size: UDim2, z: number, alpha: number?): Frame
	local f = new("Frame", {
		Name = name,
		Position = pos,
		Size = size,
		BackgroundColor3 = UiBits.DARK,
		BackgroundTransparency = alpha or 0.15,
		ZIndex = z,
	}, parent)
	UiBits.corner(f, 16)
	new(
		"UIStroke",
		{ Name = "Outline", Thickness = 3.5, Color = hex("120C1E"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		f
	)
	return f
end

-- Venster v2: donker lichaam, wit titelbord met noppen bovenaan (icoon links erbuiten), ronde rode X.
function UiBits.window2(
	parent: Instance,
	name: string,
	w: number,
	h: number,
	title: string,
	icon: string,
	light: boolean?
): (ScreenGui, Frame, TextButton)
	local gui = new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, parent)
	local root = new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(w, h),
	}, gui)
	local fit = new("UIScale", { Name = "Fit" }, root)
	local stage = new("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, root)
	new("UIScale", { Name = "Pop" }, stage)
	local shadow = new("Frame", {
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.6,
		ZIndex = 1,
	}, stage)
	UiBits.corner(shadow, 22)
	local body = new(
		"Frame",
		{ Name = "Window", Size = UDim2.fromOffset(w, h), BackgroundColor3 = UiBits.DARK, ZIndex = 2 },
		stage
	)
	UiBits.corner(body, 22)
	new("UIStroke", { Thickness = 5, Color = hex("120C1E"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, body)
	if light then
		-- licht noppenpaneel (spin, codes, settings)
		body.BackgroundColor3 = WHITE
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("F4F4F8"), hex("DDDFE8")) }, body)
		UiBits.studs(body, 22, 0.86, 34)
	else
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("3A3058"), hex("221A36")) }, body)
	end
	-- titelbord
	local pw = math.min(w * 0.62, 560)
	local plaque = new("Frame", {
		Name = "Plaque",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(w / 2, -6),
		Size = UDim2.fromOffset(pw, 86),
		BackgroundColor3 = hex("C9CBD6"),
		ZIndex = 8,
	}, stage)
	UiBits.corner(plaque, 20)
	new("UIStroke", { Thickness = 5, Color = hex("120C1E"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plaque)
	local pf = new("Frame", { Size = UDim2.new(1, 0, 1, -7), BackgroundColor3 = WHITE, ZIndex = 8 }, plaque)
	UiBits.corner(pf, 20)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("FFFFFF"), hex("E6E8F0")) }, pf)
	UiBits.studs(pf, 20, 0.82, 40)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = UiBits.FONT,
		Text = string.upper(title),
		TextSize = 48,
		TextColor3 = hex("241A3A"),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 9,
	}, pf)
	new("UIStroke", { Thickness = 2, Color = WHITE, LineJoinMode = Enum.LineJoinMode.Bevel }, t)
	local ic = UiBits.sticker(stage, icon, 118, UDim2.fromOffset(w / 2 - pw / 2 - 34, -14), 10)
	ic.Rotation = -10
	-- ronde rode X
	local close = new("TextButton", {
		Name = "Close",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(w - 6, -2),
		Size = UDim2.fromOffset(66, 66),
		BackgroundColor3 = hex("8E0018"),
		ZIndex = 11,
	}, stage)
	UiBits.corner(close, 33)
	new("UIStroke", { Thickness = 4, Color = hex("120C1E"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, close)
	local cf = new("Frame", { Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = WHITE, ZIndex = 11 }, close)
	UiBits.corner(cf, 33)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("FF5A4A"), hex("E0102A")) }, cf)
	UiBits.label(close, "X", 36, UDim2.fromOffset(33, 30), 12)
	local csc = new("UIScale", {}, close)
	close.MouseEnter:Connect(function()
		TweenService:Create(csc, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1.1 }):Play()
	end)
	close.MouseLeave:Connect(function()
		TweenService:Create(csc, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	local function refit()
		local v = gui.AbsoluteSize
		if v.Y > 10 then
			if v.Y < 600 then
				-- telefoon: zo groot mogelijk, kleine marges (notch links/rechts ~45 pt)
				-- iets lager, zodat titel en icoon vrij blijven van de Roblox-knoppen linksboven
				fit.Scale = math.min(1, (v.Y - 56) / (h + 60), (v.X - 90) / (w + 40))
				root.Position = UDim2.new(0.5, 0, 0.5, 20)
			else
				root.Position = UDim2.fromScale(0.5, 0.53)
				fit.Scale = math.min(1, (v.Y - 90) / (h + 110), (v.X - 30) / (w + 90))
			end
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	return gui, body, close
end

return UiBits
