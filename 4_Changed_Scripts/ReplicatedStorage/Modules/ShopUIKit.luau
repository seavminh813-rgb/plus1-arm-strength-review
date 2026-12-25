-- ShopUIKit (from folk-pet-sim-ui): glossy candy-gradient simulator UI primitives & tokens.
local ICON = {
	rays = "rbxassetid://101267161684975",
	spark = "rbxasset://textures/particles/sparkles_main.dds",
}
local RBX = utf8.char(0xE002)
local INK = Color3.fromHex("1B1430")
local WHITE = Color3.new(1, 1, 1)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local LIME = { "E4FF5C", "A8EE24", "6EC20E" }
local NAVY = { "24566E", "173A4D", "102A39" }
local GREY = { "8A93A8", "5E6680", "434A60" }
local RED = { "FF7A86", "F23A4E", "B5102A" }
local GOLD = { "FFF08A", "FFC23A", "E8900E" }

local function rgb(h) return Color3.fromHex(h) end

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(p, r)
	return new("UICorner", p, { CornerRadius = r == "full" and UDim.new(0.5, 0) or UDim.new(0, r) })
end

local function stroke(p, t, c, tr)
	return new("UIStroke", p, {
		Thickness = t, Color = c or INK, Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round,
	})
end

local function grad(p, hexes, rot)
	local kp = {}
	for i, h in ipairs(hexes) do
		kp[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #hexes - 1), rgb(h))
	end
	return new("UIGradient", p, { Color = ColorSequence.new(kp), Rotation = rot or 90 })
end

local function frame(p, name, x, y, w, h, color, props)
	local f = new("Frame", p, {
		Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or WHITE, BorderSizePixel = 0,
	})
	for k, v in props or {} do f[k] = v end
	return f
end

local function text(p, name, str, x, y, w, h, size, props, opts)
	opts = opts or {}
	local function make(n, dy, isShadow)
		local t = new("TextLabel", p, {
			Name = n, Text = str, Position = UDim2.fromOffset(x, y + dy), Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1, FontFace = FONT, TextSize = size, TextColor3 = WHITE, ZIndex = 3,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		})
		for k, v in props or {} do t[k] = v end
		if isShadow then
			t.TextColor3 = INK
			t.ZIndex -= 1
		end
		if opts.stroke ~= false then
			new("UIStroke", t, {
				Thickness = math.max(1.6, size * 0.075), Color = opts.stroke or INK,
				LineJoinMode = Enum.LineJoinMode.Round,
			})
		end
		return t
	end
	if opts.shadow then make(name .. "Shadow", math.max(2, math.floor(size * 0.07)), true) end
	return make(name, 0, false)
end

local function gloss(p, r, alpha, frac)
	local small = p.Size.Y.Offset > 0 and p.Size.Y.Offset <= 80
	if not small then return end
	local g = frame(p, "Gloss", 3, 3, 0, 0, WHITE, {
		Size = UDim2.new(1, -6, frac or 0.48, 0),
		BackgroundTransparency = alpha or 0.45, ZIndex = 1,
	})
	corner(g, r == "full" and "full" or math.max(2, r - 3))
	new("UIGradient", g, {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.6, 0.7),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	local rim = frame(p, "Rim", 2, 2, 0, 0, WHITE, { Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, ZIndex = 1 })
	corner(rim, r == "full" and "full" or math.max(2, r - 2))
	stroke(rim, 1.5, WHITE, 0.55)
	return g
end

local function card(p, name, x, y, w, h, r, hexes, rot)
	local c = frame(p, name, x, y, w, h, WHITE)
	corner(c, r)
	stroke(c, 3)
	grad(c, hexes, rot or 90)
	return c
end

local function button(p, name, str, x, y, w, h, hexes, size, props, labelColor)
	local r = math.min(14, math.floor(h / 2))
	local b = new("TextButton", p, {
		Name = name, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2,
	})
	b:SetAttribute("Juicy", true)
	corner(b, r)
	stroke(b, 3)
	grad(b, hexes, 90).Name = "FaceGrad"
	local lip = frame(b, "Lip", 0, 0, 0, 0, Color3.new(0, 0, 0), {
		Size = UDim2.new(1, 0, 0.55, 0), Position = UDim2.new(0, 0, 0.45, 0), ZIndex = 2,
	})
	corner(lip, r)
	new("UIGradient", lip, {
		Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.82) }),
	})
	gloss(b, r, 0.55, 0.5)
	text(b, "Label", str, 0, -2, 0, 0, size or 22, {
		Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4,
		TextColor3 = labelColor or WHITE,
	})
	for k, v in props or {} do b[k] = v end
	return b
end

local function chip(p, name, str, x, y, w, h, hexes, size, rot, opts)
	opts = opts or {}
	local c = frame(p, name, x, y, w, h, WHITE, { Rotation = rot or 0, ZIndex = 5 })
	corner(c, opts.r or 8)
	stroke(c, opts.rimT or 2.5, opts.rim or INK)
	grad(c, hexes, 90)
	gloss(c, opts.r or 8, 0.6, 0.5)
	text(c, "Label", str, 0, 0, 0, 0, size or 15, {
		Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6,
		TextColor3 = opts.color or WHITE,
	}, { stroke = opts.stroke })
	return c
end

return {
	ICON = ICON, RBX = RBX, INK = INK, WHITE = WHITE, FONT = FONT,
	LIME = LIME, NAVY = NAVY, GREY = GREY, RED = RED, GOLD = GOLD,
	rgb = rgb, new = new, corner = corner, stroke = stroke, grad = grad,
	frame = frame, text = text, gloss = gloss, card = card, button = button, chip = chip,
}
