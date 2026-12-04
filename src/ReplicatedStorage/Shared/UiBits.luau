--!strict
-- Gedeelde Folk Stud-bouwstenen voor eigen schermen (zelfde regels als de kit en de HUD):
-- felle verlopen, dikke zwarte rand, noppen op wat je kan indrukken, tekst met 3.7 Bevel-rand,
-- iconen als sticker met zwarte rand + schaduw, knoppen schalen vanuit hun midden.
-- window() maakt dezelfde structuur als de kit (Root/Fit, Stage/Pop), zodat FolkStudUI.show werkt.

local TweenService = game:GetService("TweenService")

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

return UiBits
