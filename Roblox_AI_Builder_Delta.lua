--[[
ROBLOX AI BUILDER - Delta client-side edition
Aviso: este script cria conteudo LOCAL no cliente. Delta nao transforma o cliente
no editor Roblox Studio Lite e nao consegue salvar/publicar alteracoes no projeto.
Use apenas em experiencias suas ou onde tenha permissao.
]]

-- ========================= SERVICOS E BASE =========================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local Workspace = game:GetService("Workspace")

local function C3(r,g,b) return Color3.fromRGB(r,g,b) end
local function V3(x,y,z) return Vector3.new(x,y,z) end
local function v3(v)
    if typeof(v) == "Vector3" then return v end
    if type(v) == "table" then return V3(tonumber(v[1] or v.x) or 0, tonumber(v[2] or v.y) or 0, tonumber(v[3] or v.z) or 0) end
    return V3(0,0,0)
end
local function rad(v) return math.rad(v) end
local abs, floor, sin, cos = math.abs, math.floor, math.sin, math.cos
local function clamp(v,a,b) return math.max(a, math.min(b, tonumber(v) or a)) end
local function colorOf(value, fallback)
    if typeof(value)=="Color3" then return value end
    if type(value)=="string" then
        local hex=value:gsub("#","")
        if #hex==6 then
            local ok,c=pcall(function() return C3(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16)) end)
            if ok and c then return c end
        end
    end
    return fallback or C3(170,170,170)
end

local function track(fn)
    -- Mantem callbacks de limpeza sem depender de um gerenciador externo.
    _G.__ROBLOX_AI_CLEANUPS = _G.__ROBLOX_AI_CLEANUPS or {}
    table.insert(_G.__ROBLOX_AI_CLEANUPS, fn)
end

local function mountGui(gui)
    local pg = LocalPlayer:WaitForChild("PlayerGui")
    gui.Parent = pg
end

local function makePart(parent, name, size, cf, color, material, props)
    local part = Instance.new("Part")
    part.Name = name or "AI_Part"
    part.Size = size or V3(4,1,4)
    part.CFrame = cf or CFrame.new()
    part.Anchored = true
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Color = color or C3(180,180,180)
    local mat = material and Enum.Material[material]
    if mat then part.Material = mat end
    for k,v in pairs(props or {}) do pcall(function() part[k] = v end) end
    part.Parent = parent
    return part
end

-- ========================= CONSTRUTOR BASE =========================
local B = {}
local Gen = {}
local F = {}
local State = {}
function B.registerGui(gui) B._lastGui = gui end

function B.new(name, at, width)
    local model = Instance.new("Model")
    model.Name = tostring(name or "AI_Model")
    model.Parent = Workspace
    local origin = typeof(at) == "Vector3" and at or (typeof(at) == "CFrame" and at.Position or V3(0,5,0))
    local base = makePart(model, "Origin", V3(0.2,0.2,0.2), CFrame.new(origin), C3(255,255,255), "SmoothPlastic", {Transparency=1, CanCollide=false})
    model.PrimaryPart = base
    local api = {model=model, base=base, origin=origin, width=width or 10}
    function api:group(n, offset)
        local m = Instance.new("Model")
        m.Name = n or "Group"
        m.Parent = self.model
        local groupOrigin = self.origin + (offset or V3(0,0,0))
        local group = {model=m, base=self.base, origin=groupOrigin}
        function group:box(pos,size,color,material,opts)
            return makePart(m,(opts and opts.name) or n or "Part",v3(size),CFrame.new(groupOrigin + v3(pos)),colorOf(color),material,opts)
        end
        function group:ball(pos,diam,color,material,opts)
            local part=self:box(pos,V3(diam,diam,diam),color,material,opts)
            part.Shape=Enum.PartType.Ball
            return part
        end
        return group
    end
    function api:box(pos,size,color,material,opts)
        local cf = CFrame.new(self.origin + v3(pos))
        local c = colorOf(color)
        return makePart(self.model,(opts and opts.name) or "Part",v3(size),cf,c,material,opts)
    end
    function api:ball(pos,diam,color,material,opts)
        local part = self:box(pos,V3(diam,diam,diam),color,material,opts)
        part.Shape = Enum.PartType.Ball
        return part
    end
    function api:wedge(pos,size,color,material,opts)
        local part = self:box(pos,size,color,material,opts)
        part.Shape = Enum.PartType.Wedge
        return part
    end
    return api
end

local function roof(c, y, w, d, color)
    c:box(V3(0,y,0),V3(w+1,1,d+1),color or "#343943","Slate",{name="Roof"})
end

function Gen.house(c,o)
    o=o or {}; local w=o.width or 16; local d=o.depth or 14; local h=o.height or 9
    c:box(V3(0,h/2,0),V3(w,h,d),o.wallColor or "#D8D4CB","Concrete",{name="Walls"})
    c:box(V3(0,0.2,0),V3(w+1,0.4,d+1),"#77736C","Concrete",{name="Foundation"})
    c:box(V3(0,h+0.5,0),V3(w+2,1,d+2),o.roofColor or "#343943","Slate",{name="Roof"})
    for _,x in ipairs({-w/2+2,w/2-2}) do
        c:box(V3(x,h*0.58,-d/2-0.06),V3(2.2,2.4,0.12),"#8CC9E8","Glass",{name="Window"})
    end
    c:box(V3(0,2,-d/2-0.08),V3(2.2,4,0.18),"#65452F","Wood",{name="FrontDoor"})
end
function Gen.mansion(c,o)
    o=o or {}; local w=o.width or 36
    Gen.house(c,{width=w,depth=o.depth or 26,height=11})
    c:box(V3(0,13,0),V3(w*.72,7,20),"#E0DDD5","Concrete",{name="UpperFloor"})
    c:box(V3(0,17,0),V3(w*.75,1,21),"#30343D","Slate",{name="UpperRoof"})
end
function Gen.building(c,o)
    o=o or {}; local w=o.width or 26; local d=o.depth or 22; local h=o.height or 36
    c:box(V3(0,h/2,0),V3(w,h,d),"#AEB7C2","Concrete",{name="Building"})
    for y=5,h-2,6 do
        for x=-w/2+3,w/2-3,6 do c:box(V3(x,y,-d/2-.07),V3(3,2.5,.14),"#75B9D6","Glass",{name="Window"}) end
    end
    c:box(V3(0,h+.4,0),V3(w+1,.8,d+1),"#343943","Metal",{name="Roof"})
end
function Gen.tree(c,o)
    o=o or {}; local h=o.height or 12
    c:box(V3(0,h*.28,0),V3(1.2,h*.55,1.2),"#765034","Wood",{name="Trunk"})
    local crown=c:ball(V3(0,h*.8,0),h*.65,o.kind=="pine" and "#315B43" or "#43834B","Grass",{name="Crown"})
end
function Gen.car(c,o)
    c:box(V3(0,1,0),V3(8,1.5,4),"#C43D3D","Metal",{name="CarBody"})
    c:box(V3(0,2,0),V3(4,1.2,3),"#7DB6D2","Glass",{name="Cabin"})
    for _,x in ipairs({-2.7,2.7}) do for _,z in ipairs({-2.1,2.1}) do
        local w=c:ball(V3(x,.45,z),1.2,"#202124","Rubber",{name="Wheel"}); w.Shape=Enum.PartType.Cylinder
    end end
end
function Gen.road(c,o) local w=o.width or 16; c:box(V3(0,.05,0),V3(w,.2,o.length or 100),"#303238","Asphalt",{name="Road"}) end
function Gen.streetlamp(c,o)
    c:box(V3(0,5,0),V3(.35,10,.35),"#454B55","Metal",{name="Pole"})
    c:box(V3(1,10,0),V3(2,.25,.25),"#454B55","Metal",{name="Arm"})
    local l=c:ball(V3(2,9.8,0),.8,"#FFE6A1","Neon",{name="Lamp",collide=false})
end
function Gen.pool(c,o)
    local w=o.width or 18; local d=o.depth or 10
    c:box(V3(0,.1,0),V3(w,.5,d),"#A7B5C4","Concrete",{name="PoolRim"})
    c:box(V3(0,.38,0),V3(w-1,.12,d-1),"#269BCB","Glass",{name="Water",Transparency=.25})
end
function Gen.fountain(c,o)
    c:ball(V3(0,.5,0),5,"#B9C3CE","Concrete",{name="Basin"})
    c:box(V3(0,2,0),V3(1,3,1),"#B9C3CE","Marble",{name="Center"})
end
function Gen.structure(c,o)
    local w=o.width or 12
    for _,x in ipairs({-w/2,w/2}) do c:box(V3(x,5,0),V3(.5,10,.5),"#747D88","Metal") end
    c:box(V3(0,10,0),V3(w,.6,.6),"#747D88","Metal")
end
function Gen.decor(c,o) c:box(V3(0,1,0),V3(2,2,2),o.color or "#8C929B","Metal",{name=o.name or "Decor"}) end
function Gen.fence(c,a,b,o)
    local from,to=v3(a),v3(b); local delta=to-from; local len=delta.Magnitude
    local count=math.max(2,math.floor(len/4))
    for i=0,count do
        local p=from+delta*(i/count)
        c:box(p+V3(0,1.2,0),V3(.25,2.4,.25),"#765034","Wood",{name="FencePost"})
    end
    c:box((from+to)/2+V3(0,1.6,0),V3(len,.25,.2),"#765034","Wood",{name="FenceRail"})
end
function Gen.city(c,o)
    o=o or {}; local blocks=clamp(o.blocks or 3,1,5); local gap=o.blockSize or 64
    for x=1,blocks do for z=1,blocks do
        local px=(x-(blocks+1)/2)*gap; local pz=(z-(blocks+1)/2)*gap
        local sub=B.new("Quadra "..x.."-"..z,c.origin+V3(px,0,pz),gap)
        if (x+z)%3==0 then Gen.building(sub,{width=24,depth=22,height=24+(x%3)*8})
        else Gen.house(sub,{width=20,depth=18,height=9}) end
    end end
end
function F.bench(c,pos,rot)
    c:box(pos+V3(0,1,0),V3(4,.3,1.2),"#765034","Wood",{name="Seat"})
    c:box(pos+V3(0,1.8,-.5),V3(4,1.5,.25),"#765034","Wood",{name="Back"})
end
for _,kind in ipairs({"sofa","armchair","table","coffeeTable","chair","bed","lamp","bookshelf","tv","desk","wardrobe","plant","rug","counter"}) do
    F[kind]=function(c,pos,rot,color)
        local col=color or "#80664F"
        c:box(pos+V3(0,1,0),V3(kind=="sofa" and 4 or 2,kind=="bed" and .5 or 1,kind=="sofa" and 2 or 2),col,"Wood",{name=kind})
    end
end


-- ============================================================================
--  WRAPPERS PUBLICOS DOS GERADORES (cada um cria seu proprio Model organizado)
-- ============================================================================
local function wrap(name, defName, width, fn)
	B[name] = function(o)
		o = o or {}
		local c = B.new(o.name or defName, o.at, (type(width) == "function" and width(o)) or width)
		fn(c, o)
		return c
	end
end
wrap("house", "Casa", function(o) return (o.width or 16) + 24 end, Gen.house)
wrap("mansion", "Mansao", 120, Gen.mansion)
wrap("building", "Predio", function(o) return (o.width or 26) + 6 end, Gen.building)
wrap("tree", "Arvore", 14, Gen.tree)
wrap("car", "Carro", 10, Gen.car)
wrap("road", "Rua", function(o) return o.width or 16 end, Gen.road)
wrap("streetlamp", "Poste", 6, Gen.streetlamp)
wrap("pool", "Piscina", function(o) return (o.width or 18) + 10 end, Gen.pool)
wrap("fountain", "Fonte", 16, Gen.fountain)
wrap("structure", "Estrutura", 16, Gen.structure)
wrap("decor", "Objeto", 6, Gen.decor)
B.bench = function(o) o = o or {} local c = B.new(o.name or "Banco", o.at, 8) F.bench(c, V3(0, 0, 0), 0) return c end
B.fence = function(o)
	o = o or {}
	local c = B.new(o.name or "Cerca", o.at, (o.length or 30) + 2)
	local len = o.length or 30
	Gen.fence(c, o.from and v3(o.from) or V3(-len / 2, 0, 0), o.to and v3(o.to) or V3(len / 2, 0, 0), o)
	return c
end
B.garden = function(o)
	o = o or {}
	local W, D = o.width or 30, o.depth or 24
	local c = B.new(o.name or "Jardim", o.at, W + 4)
	c:box(V3(0, 0.1, 0), V3(W, 0.2, D), "#5E8A43", "Grass", { name = "Lawn" })
	c:box(V3(0, 0.25, 0), V3(3.4, 0.12, D), "#A89F91", "Cobblestone", { name = "Path" })
	for i = 1, math.floor(W / 9) do
		local x = -W / 2 + i * W / (math.floor(W / 9) + 1)
		if abs(x) > 4 then Gen.tree(c:group("Arvore", V3(x, 0, -D / 4)), { kind = (i % 2 == 0) and "pine" or "oak", height = 14 + (i % 3) * 3, seed = i }) end
	end
	for i = -3, 3 do
		if i ~= 0 then
			c:box(V3(i * 2.6, 0.9, D / 2 - 2), V3(2, 1.4, 1.4), "#2F6B3A", "Grass", { name = "Hedge" })
			c:ball(V3(i * 2.6 + 0.4, 1.7, D / 2 - 2), 0.8, ({ "#E85D75", "#F2C94C", "#9B6BFF" })[i % 3 + 1] or "#E85D75", "Neon", { collide = false, name = "Flower" })
		end
	end
	F.bench(c, V3(6, 0, D / 4), -90)
	return c
end
B.city = function(o)
	o = o or {}
	local at = o.at
	if o.layer and o.layer ~= "all" and o.layer ~= "roads" and State.cityBase and not at then at = State.cityBase end
	local blocks = clamp(o.blocks or 3, 1, 5)
	local c = B.new(o.name or "Cidade", at, (blocks * ((o.blockSize or 64) + 26)) + 40)
	if o.layer == "roads" or o.layer == nil or o.layer == "all" then State.cityBase = c.base end
	Gen.city(c, o)
	return c
end
B.F = F
B.furniture = function(kind, o)
	o = o or {}
	local fn = F[kind]
	if not fn then error("Movel desconhecido: " .. tostring(kind) .. " (use sofa, armchair, table, coffeeTable, chair, bed, lamp, bookshelf, tv, desk, wardrobe, plant, rug, counter, bench)", 0) end
	local c = B.new(o.name or kind, o.at, 10)
	if kind == "plant" or kind == "lamp" or kind == "bookshelf" or kind == "tv" or kind == "desk" or kind == "wardrobe" or kind == "bench" then
		fn(c, V3(0, 0, 0), o.rot or 0, o.color)
	else
		fn(c, V3(0, 0, 0), o.rot or 0, o.color or o.w, o.d, o.h, o.color)
	end
	return c
end

-- ============================================================================
--  UIK : kit de interface (usado pela IA para criar HUDs, menus, lojas...)
-- ============================================================================
local UIK = {}
function UIK.tween(o, props, t, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function new(class, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do if k ~= "Parent" then o[k] = v end end
	for _, ch in ipairs(children or {}) do ch.Parent = o end
	if props and props.Parent then o.Parent = props.Parent end
	return o
end
function UIK.corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8), Parent = p }) end
function UIK.stroke(p, color, th, tr) return new("UIStroke", { Color = color or C3(70, 76, 92), Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p }) end
function UIK.gradient(p, c0, c1, rot) return new("UIGradient", { Color = ColorSequence.new(c0, c1), Rotation = rot or 90, Parent = p }) end
function UIK.pad(p, l, t, r, b) return new("UIPadding", { PaddingLeft = UDim.new(0, l or 8), PaddingTop = UDim.new(0, t or l or 8), PaddingRight = UDim.new(0, r or l or 8), PaddingBottom = UDim.new(0, b or t or l or 8), Parent = p }) end
function UIK.list(p, gap, dir) return new("UIListLayout", { Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = dir or Enum.FillDirection.Vertical, Parent = p }) end

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold
pcall(function() FONT = Enum.Font.BuilderSans end)
pcall(function() FONT_BOLD = Enum.Font.BuilderSansBold end)

local THEME = { bg = C3(20, 22, 30), card = C3(32, 36, 48), line = C3(62, 68, 86), text = C3(236, 239, 246), sub = C3(150, 158, 176), accent = C3(61, 111, 255), ok = C3(72, 199, 142), bad = C3(240, 92, 105) }
UIK.theme = THEME

function UIK.screen(name)
	local sg = new("ScreenGui", { Name = name or "AI_GUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50 })
	mountGui(sg)
	B.registerGui(sg)
	return sg
end
function UIK.panel(parent, props)
	local f = new("Frame", { BackgroundColor3 = THEME.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0 })
	for k, v in pairs(props or {}) do f[k] = v end
	UIK.corner(f, 14)
	UIK.stroke(f, THEME.line, 1, 0.2)
	UIK.gradient(f, C3(255, 255, 255), C3(205, 212, 235), 90).Transparency = NumberSequence.new(0.9, 0.96)
	f.Parent = parent
	return f
end
function UIK.label(parent, text, props)
	local l = new("TextLabel", { BackgroundTransparency = 1, Text = text or "", TextColor3 = THEME.text, Font = FONT, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true })
	for k, v in pairs(props or {}) do l[k] = v end
	l.Parent = parent
	return l
end
function UIK.button(parent, text, cb, props)
	local b = new("TextButton", { Text = text or "", Font = FONT_BOLD, TextSize = 14, TextColor3 = C3(255, 255, 255), BackgroundColor3 = THEME.accent, AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 38) })
	for k, v in pairs(props or {}) do b[k] = v end
	UIK.corner(b, 10)
	local base = b.BackgroundColor3
	b.MouseEnter:Connect(function() UIK.tween(b, { BackgroundColor3 = base:Lerp(C3(255, 255, 255), 0.14) }, 0.12) end)
	b.MouseLeave:Connect(function() UIK.tween(b, { BackgroundColor3 = base }, 0.12) end)
	b.MouseButton1Down:Connect(function() UIK.tween(b, { Size = b.Size - UDim2.fromOffset(4, 2) }, 0.06) end)
	b.MouseButton1Up:Connect(function() UIK.tween(b, { Size = b.Size + UDim2.fromOffset(4, 2) }, 0.08) end)
	if cb then b.MouseButton1Click:Connect(function() local ok, err = pcall(cb) if not ok then warn("[AI GUI] " .. tostring(err)) end end) end
	b.Parent = parent
	return b
end
function UIK.bar(parent, o)
	o = o or {}
	local h = o.height or 16
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h + 16), Parent = parent })
	local lab = UIK.label(holder, o.label or "", { Size = UDim2.new(0.5, 0, 0, 14), TextSize = 12, TextColor3 = THEME.sub })
	local val = UIK.label(holder, "", { Size = UDim2.new(0.5, 0, 0, 14), Position = UDim2.new(0.5, 0, 0, 0), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right })
	local track = new("Frame", { Position = UDim2.new(0, 0, 1, -h), Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C3(14, 16, 22), BorderSizePixel = 0, Parent = holder })
	UIK.corner(track, h / 2)
	UIK.stroke(track, THEME.line, 1, 0.3)
	local fill = new("Frame", { Size = UDim2.new(o.value or 1, 0, 1, 0), BackgroundColor3 = o.color or THEME.ok, BorderSizePixel = 0, Parent = track })
	UIK.corner(fill, h / 2)
	UIK.gradient(fill, C3(255, 255, 255), C3(170, 170, 170), 90)
	local api = { Frame = holder, Fill = fill }
	function api:Set(f, instant)
		f = clamp(f, 0, 1)
		if instant then fill.Size = UDim2.new(f, 0, 1, 0) else UIK.tween(fill, { Size = UDim2.new(f, 0, 1, 0) }, 0.25) end
		self.value = f
	end
	function api:SetText(t) val.Text = t end
	function api:SetColor(c) fill.BackgroundColor3 = c end
	return api
end
local function popIn(frame)
	local sc = frame:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = frame })
	sc.Scale = 0.9
	UIK.tween(sc, { Scale = 1 }, 0.22, Enum.EasingStyle.Back)
end
UIK.popIn = popIn

local function guiHandle(sg, extra)
	local h = extra or {}
	h.Gui = sg
	h._conns = h._conns or {}
	function h:Destroy()
		for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
		pcall(function() sg:Destroy() end)
	end
	return h
end

B.ui = {}
B.ui.screen = UIK.screen

-- HUD: vida real (Humanoid), stamina com sprint real, moedas, mira, municao, killfeed
function B.ui.hud(o)
	o = o or {}
	local sg = UIK.screen("AI_HUD")
	local h = guiHandle(sg)
	local panel = UIK.panel(sg, { Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16) })
	UIK.pad(panel, 12, 10)
	UIK.list(panel, 4)
	popIn(panel)
	if o.health ~= false then
		h.health = UIK.bar(panel, { label = "Vida", color = C3(236, 84, 96), height = 14 })
		local function bind(char)
			local hum = char:WaitForChild("Humanoid", 5)
			if not hum then return end
			local function upd() h.health:Set(hum.Health / math.max(1, hum.MaxHealth)) h.health:SetText(floor(hum.Health) .. " / " .. floor(hum.MaxHealth)) end
			upd()
			h._conns[#h._conns + 1] = hum.HealthChanged:Connect(upd)
		end
		if LocalPlayer.Character then task.spawn(bind, LocalPlayer.Character) end
		h._conns[#h._conns + 1] = LocalPlayer.CharacterAdded:Connect(bind)
	end
	if o.stamina ~= false then
		h.stamina = UIK.bar(panel, { label = "Energia (segure Shift para correr)", color = C3(80, 170, 255), height = 10 })
		local st = 1
		h._conns[#h._conns + 1] = RunService.Heartbeat:Connect(function(dt)
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if not hum then return end
			local sprint = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and hum.MoveDirection.Magnitude > 0 and st > 0.02
			if sprint then st = math.max(0, st - dt * 0.22) hum.WalkSpeed = 26
			else st = math.min(1, st + dt * 0.15) if hum.WalkSpeed > 16 then hum.WalkSpeed = 16 end end
			h.stamina:Set(st, true)
		end)
	end
	local money = UIK.label(panel, "", { Size = UDim2.new(1, 0, 0, 20), Font = FONT_BOLD, TextSize = 15, TextColor3 = C3(255, 214, 102), Visible = o.money ~= false })
	h.coins = o.coins or 0
	money.Text = "Moedas  " .. h.coins
	function h:SetMoney(n) h.coins = n money.Text = "Moedas  " .. n end
	if o.crosshair then
		local cx = new("Frame", { Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Parent = sg })
		local parts = {}
		for _, d in ipairs({ { 0, -12, 2, 8 }, { 0, 12, 2, 8 }, { -12, 0, 8, 2 }, { 12, 0, 8, 2 } }) do
			parts[#parts + 1] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, d[1], 0.5, d[2]), Size = UDim2.fromOffset(d[3], d[4]), BackgroundColor3 = C3(255, 255, 255), BorderSizePixel = 0, Parent = cx })
		end
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3, 3), BackgroundColor3 = THEME.bad, BorderSizePixel = 0, Parent = cx })
		function h:Hitmarker()
			for _, p in ipairs(parts) do p.BackgroundColor3 = THEME.bad UIK.tween(p, { BackgroundColor3 = C3(255, 255, 255) }, 0.25) end
		end
	end
	if o.ammo then
		local am = UIK.panel(sg, { Size = UDim2.fromOffset(150, 54), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16) })
		local t = UIK.label(am, "30 / 120", { Size = UDim2.fromScale(1, 1), Font = FONT_BOLD, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Center })
		function h:SetAmmo(a, r) t.Text = a .. " / " .. r UIK.tween(t, { TextSize = 30 }, 0.05).Completed:Connect(function() UIK.tween(t, { TextSize = 26 }, 0.1) end) end
	end
	if o.killfeed ~= false and (o.ammo or o.crosshair) then
		local feed = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 60), Size = UDim2.fromOffset(240, 200), BackgroundTransparency = 1, Parent = sg })
		new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = feed })
		function h:Kill(text)
			local p = UIK.panel(feed, { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X })
			UIK.pad(p, 10, 4)
			UIK.label(p, text, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), TextWrapped = false, TextSize = 13 })
			task.delay(4, function() if p.Parent then UIK.tween(p, { BackgroundTransparency = 1 }, 0.4) task.wait(0.4) p:Destroy() end end)
		end
	end
	return h
end

-- Inventario: grade, hotbar 1-9, tecla para abrir, callback ao usar
function B.ui.inventory(o)
	o = o or {}
	local n = o.slots or 20
	local sg = UIK.screen("AI_Inventory")
	local h = guiHandle(sg, { items = {}, selected = 1, OnUse = o.onUse })
	for i, it in ipairs(o.items or {}) do h.items[i] = { name = it.name, count = it.count or 1, icon = it.icon } end
	local win = UIK.panel(sg, { Size = UDim2.fromOffset(372, 340), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false })
	UIK.pad(win, 14, 12)
	UIK.label(win, o.title or "Mochila", { Size = UDim2.new(1, 0, 0, 24), Font = FONT_BOLD, TextSize = 18 })
	local grid = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = win })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(64, 64), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	local slots, hot = {}, {}
	local hotbar = UIK.panel(sg, { Size = UDim2.fromOffset(math.min(n, 9) * 62 + 12, 70), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Visible = o.hotbar ~= false })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = hotbar })
	local function paint()
		for i = 1, n do
			local it = h.items[i]
			for _, set in ipairs({ slots, hot }) do
				local b = set[i]
				if b then
					b.Text = it and (it.name .. (it.count > 1 and ("\nx" .. it.count) or "")) or ""
					b.BackgroundColor3 = (i == h.selected) and THEME.accent or THEME.card
				end
			end
		end
	end
	local function use(i)
		h.selected = i
		paint()
		if h.items[i] and h.OnUse then pcall(h.OnUse, h.items[i], i) end
	end
	local function mk(parent, i, size)
		local b = new("TextButton", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = THEME.card, TextColor3 = THEME.text, Font = FONT, TextSize = 11, TextWrapped = true, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Text = "", Parent = parent })
		UIK.corner(b, 10)
		UIK.stroke(b, THEME.line, 1, 0.3)
		b.MouseButton1Click:Connect(function() use(i) end)
		return b
	end
	for i = 1, n do
		slots[i] = mk(grid, i, 64)
		if i <= 9 then hot[i] = mk(hotbar, i, 56) end
	end
	function h:Add(item)
		for i = 1, n do
			local it = h.items[i]
			if it and it.name == item.name then it.count = it.count + (item.count or 1) paint() return i end
		end
		for i = 1, n do
			if not h.items[i] then h.items[i] = { name = item.name, count = item.count or 1, icon = item.icon } paint() return i end
		end
		return nil
	end
	function h:Remove(name)
		for i = 1, n do if h.items[i] and h.items[i].name == name then h.items[i] = nil paint() return true end end
		return false
	end
	function h:Toggle() win.Visible = not win.Visible if win.Visible then popIn(win) end end
	h._conns[#h._conns + 1] = UserInputService.InputBegan:Connect(function(inp, gp)
		if gp then return end
		if inp.KeyCode == (o.key or Enum.KeyCode.B) then h:Toggle() end
		local k = inp.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if k >= 1 and k <= 9 and k <= n then use(k) end
	end)
	local tb = UIK.button(sg, "Mochila", function() h:Toggle() end, { Size = UDim2.fromOffset(90, 34), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundColor3 = THEME.card })
	paint()
	return h
end

-- Loja (simulacao local: moedas e itens vivem so no seu cliente)
function B.ui.shop(o)
	o = o or {}
	local sg = UIK.screen("AI_Shop")
	local h = guiHandle(sg, { coins = o.coins or 500 })
	local win = UIK.panel(sg, { Size = UDim2.fromOffset(400, 380), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false })
	UIK.pad(win, 14, 12)
	UIK.label(win, o.title or "Loja", { Size = UDim2.new(1, -110, 0, 26), Font = FONT_BOLD, TextSize = 20 })
	local cur = o.currency or "Moedas"
	local cl = UIK.label(win, "", { Size = UDim2.fromOffset(110, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C3(255, 214, 102), Font = FONT_BOLD })
	local toast = UIK.label(win, "", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), TextSize = 12, TextColor3 = THEME.sub })
	local function money() cl.Text = cur .. " " .. h.coins end
	money()
	local list = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = win })
	UIK.list(list, 8)
	for i, it in ipairs(o.items or {}) do
		local row = new("Frame", { Size = UDim2.new(1, -6, 0, 62), BackgroundColor3 = THEME.card, BorderSizePixel = 0, LayoutOrder = i, Parent = list })
		UIK.corner(row, 10)
		UIK.label(row, it.name, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -120, 0, 20), Font = FONT_BOLD })
		UIK.label(row, it.desc or "", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -120, 0, 24), TextSize = 12, TextColor3 = THEME.sub })
		UIK.button(row, tostring(it.price), function()
			if h.coins >= it.price then
				h.coins = h.coins - it.price
				money()
				toast.Text = "Comprou " .. it.name
				toast.TextColor3 = THEME.ok
				if o.inventory then o.inventory:Add({ name = it.name }) end
				if o.onBuy then o.onBuy(it) end
			else
				toast.Text = "Saldo insuficiente"
				toast.TextColor3 = THEME.bad
				local p = row.Position
				UIK.tween(row, { BackgroundColor3 = C3(90, 40, 48) }, 0.1).Completed:Connect(function() UIK.tween(row, { BackgroundColor3 = THEME.card }, 0.25) end)
			end
		end, { Size = UDim2.fromOffset(84, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
	end
	function h:Toggle() win.Visible = not win.Visible if win.Visible then popIn(win) end end
	function h:SetCoins(n) h.coins = n money() end
	UIK.button(sg, o.title or "Loja", function() h:Toggle() end, { Size = UDim2.fromOffset(90, 34), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -58), BackgroundColor3 = THEME.card })
	return h
end

-- Lobby em tela cheia
function B.ui.lobby(o)
	o = o or {}
	local sg = UIK.screen("AI_Lobby")
	local h = guiHandle(sg)
	local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C3(12, 14, 22), BorderSizePixel = 0, Parent = sg })
	UIK.gradient(bg, o.color1 or C3(28, 38, 84), o.color2 or C3(10, 12, 20), 60)
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = bg })
	UIK.list(box, 10).HorizontalAlignment = Enum.HorizontalAlignment.Center
	UIK.label(box, o.title or "Meu Jogo", { Size = UDim2.new(1, 0, 0, 56), Font = FONT_BOLD, TextSize = 42, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	UIK.label(box, o.subtitle or "", { Size = UDim2.new(1, 0, 0, 22), TextSize = 15, TextColor3 = THEME.sub, TextXAlignment = Enum.TextXAlignment.Center })
	local function close()
		UIK.tween(bg, { BackgroundTransparency = 1 }, 0.3)
		for _, d in ipairs(bg:GetDescendants()) do
			if d:IsA("TextButton") or d:IsA("TextLabel") then UIK.tween(d, { TextTransparency = 1, BackgroundTransparency = 1 }, 0.3) end
		end
		task.delay(0.35, function() if sg.Parent then sg.Enabled = false end end)
	end
	h.Close = close
	for _, b in ipairs(o.buttons or { { text = "Jogar" } }) do
		UIK.button(box, b.text, function() if b.callback then b.callback() end if b.close ~= false and (b.text == "Jogar" or b.close) then close() end end, { Size = UDim2.new(1, 0, 0, 46), TextSize = 17, BackgroundColor3 = b.color or THEME.accent })
	end
	popIn(box)
	return h
end

-- Configuracoes com toggles e sliders reais
function B.ui.settings(o)
	o = o or {}
	local sg = UIK.screen("AI_Settings")
	local h = guiHandle(sg, { values = {} })
	local win = UIK.panel(sg, { Size = UDim2.fromOffset(360, 0), AutomaticSize = Enum.AutomaticSize.Y, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false })
	UIK.pad(win, 16, 14)
	UIK.list(win, 10)
	UIK.label(win, o.title or "Configuracoes", { Size = UDim2.new(1, 0, 0, 26), Font = FONT_BOLD, TextSize = 20 })
	for _, t in ipairs(o.toggles or {}) do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = win })
		UIK.label(row, t.label, { Size = UDim2.new(1, -60, 1, 0) })
		local on = t.default == true
		local tr = new("TextButton", { Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(44, 24), BackgroundColor3 = on and THEME.accent or THEME.line, AutoButtonColor = false, BorderSizePixel = 0, Parent = row })
		UIK.corner(tr, 12)
		local kn = new("Frame", { Size = UDim2.fromOffset(18, 18), Position = on and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9), BackgroundColor3 = C3(255, 255, 255), BorderSizePixel = 0, Parent = tr })
		UIK.corner(kn, 9)
		h.values[t.label] = on
		tr.MouseButton1Click:Connect(function()
			on = not on
			h.values[t.label] = on
			UIK.tween(tr, { BackgroundColor3 = on and THEME.accent or THEME.line }, 0.15)
			UIK.tween(kn, { Position = on and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9) }, 0.15)
			if t.callback then pcall(t.callback, on) end
		end)
	end
	for _, s in ipairs(o.sliders or {}) do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = win })
		local val = s.default or s.min
		local vl = UIK.label(row, "", { Size = UDim2.new(1, 0, 0, 18), TextSize = 13 })
		local track = new("Frame", { Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = THEME.line, BorderSizePixel = 0, Parent = row })
		UIK.corner(track, 4)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = THEME.accent, BorderSizePixel = 0, Parent = track })
		UIK.corner(fill, 4)
		local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C3(255, 255, 255), BorderSizePixel = 0, Parent = track })
		UIK.corner(knob, 8)
		local function set(v, fire)
			v = clamp(v, s.min, s.max)
			val = v
			local f = (v - s.min) / math.max(1e-6, (s.max - s.min))
			fill.Size = UDim2.fromScale(f, 1)
			knob.Position = UDim2.fromScale(f, 0.5)
			vl.Text = s.label .. ": " .. string.format("%.1f", v)
			h.values[s.label] = v
			if fire and s.callback then pcall(s.callback, v) end
		end
		set(val, false)
		local drag = false
		local function fromInput(inp) set(s.min + (s.max - s.min) * clamp((inp.Position.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1), true) end
		track.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then drag = true fromInput(inp) end
		end)
		h._conns[#h._conns + 1] = UserInputService.InputChanged:Connect(function(inp)
			if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then fromInput(inp) end
		end)
		h._conns[#h._conns + 1] = UserInputService.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then drag = false end
		end)
	end
	function h:Toggle() win.Visible = not win.Visible if win.Visible then popIn(win) end end
	UIK.button(sg, "Opcoes", function() h:Toggle() end, { Size = UDim2.fromOffset(90, 34), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -100), BackgroundColor3 = THEME.card })
	return h
end

-- ============================================================================
--  Anim : animacoes (reais quando possivel; o resto e declarado como tal)
-- ============================================================================
local Anim = { _loops = {}, _track = nil, _proc = nil }
-- IDs oficiais das animacoes padrao do Roblox. Podem mudar; o script verifica o carregamento.
local R15 = {
	idle = "507766388", walk = "507777826", run = "507767714", jump = "507765000", fall = "507767968", climb = "507765644",
	dance = "507771019", dance2 = "507776043", dance3 = "507777268", wave = "507770239", point = "507770453",
	cheer = "507770677", laugh = "507770818", sit = "2506281703",
}
local R6 = {
	idle = "180435571", walk = "180426354", run = "180426354", jump = "125750702", fall = "180436148", climb = "180436334",
	dance = "182435998", dance2 = "182436842", dance3 = "182491037", wave = "128777973", point = "128853357",
	cheer = "129423030", laugh = "129423131",
}
local LOOPED = { idle = true, walk = true, run = true, climb = true, dance = true, dance2 = true, dance3 = true, sit = true }

local function charParts()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, hum
end

function Anim.stop()
	if Anim._track then pcall(function() Anim._track:Stop(0.2) end) Anim._track = nil end
	if Anim._proc then
		pcall(function() Anim._proc.conn:Disconnect() end)
		pcall(function()
			for _, m in pairs(Anim._proc.motors) do m.Transform = CFrame.new() end
			if Anim._proc.animate then Anim._proc.animate.Disabled = false end
		end)
		Anim._proc = nil
	end
end

-- animacao REAL (AnimationTrack). Retorna ok, mensagem
function Anim.play(name)
	local char, hum = charParts()
	if not hum then return false, "Personagem/Humanoid nao encontrado." end
	local rig = hum.RigType == Enum.HumanoidRigType.R6 and R6 or R15
	local id = rig[tostring(name):lower()]
	if not id then
		local names = {}
		for k in pairs(rig) do names[#names + 1] = k end
		table.sort(names)
		return false, "Animacao '" .. tostring(name) .. "' inexistente. Disponiveis: " .. table.concat(names, ", ")
	end
	Anim.stop()
	local animator = hum:FindFirstChildOfClass("Animator") or hum:FindFirstChild("Animator")
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. id
	local track
	local ok, err = pcall(function() track = (animator or hum):LoadAnimation(anim) end)
	if not ok or not track then return false, "Falha ao carregar animacao: " .. tostring(err) end
	local t0 = os.clock()
	while track.Length == 0 and os.clock() - t0 < 3 do task.wait(0.1) end
	if track.Length == 0 then return false, "O asset da animacao nao carregou (id " .. id .. "); pode ter sido removido ou o jogo bloqueia." end
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = LOOPED[tostring(name):lower()] == true
	track:Play(0.2)
	Anim._track = track
	return true, "Animacao REAL '" .. name .. "' (AnimationTrack, id " .. id .. ", " .. (rig == R6 and "R6" or "R15") .. ") tocando no seu personagem."
end

-- animacao PROCEDURAL (Motor6D): so voce ve, apenas R15. Declarado como tal.
function Anim.procedural(name)
	local char, hum = charParts()
	if not hum then return false, "Personagem nao encontrado." end
	if hum.RigType ~= Enum.HumanoidRigType.R15 then return false, "Procedural so suporta R15; use Anim.play." end
	Anim.stop()
	local motors = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") then motors[(d.Name:gsub("%s", ""))] = d end
	end
	local animate = char:FindFirstChild("Animate")
	if animate then animate.Disabled = true end
	for _, t in ipairs(hum:GetPlayingAnimationTracks()) do t:Stop(0.1) end
	local A = CFrame.Angles
	local t0 = os.clock()
	local nm = tostring(name):lower()
	local function pose(t)
		local s = math.sin(t * 8)
		if nm == "wave" then
			return { RightShoulder = A(0, 0, rad(150 + 14 * s)), Neck = A(0, rad(8 * math.sin(t * 2)), 0) }
		elseif nm == "walk" or nm == "run" then
			local k = nm == "run" and 1.6 or 1
			local ss = math.sin(t * 8 * k)
			local amp = nm == "run" and 50 or 32
			return { RightHip = A(rad(amp * ss), 0, 0), LeftHip = A(rad(-amp * ss), 0, 0), RightShoulder = A(rad(-amp * 0.8 * ss), 0, 0), LeftShoulder = A(rad(amp * 0.8 * ss), 0, 0), Waist = A(0, rad(6 * ss), 0) }
		else -- dance
			local s2 = math.sin(t * 6)
			return { RightShoulder = A(0, 0, rad(130 + 30 * s2)), LeftShoulder = A(0, 0, rad(-130 - 30 * s2)), Waist = A(0, rad(18 * s2), rad(6 * s2)), RightHip = A(rad(18 * s2), 0, 0), LeftHip = A(rad(-18 * s2), 0, 0), Neck = A(0, rad(14 * s2), 0) }
		end
	end
	local conn = RunService.RenderStepped:Connect(function()
		local p = pose(os.clock() - t0)
		for k, cf in pairs(p) do if motors[k] then motors[k].Transform = cf end end
	end)
	Anim._proc = { conn = conn, motors = motors, animate = animate }
	return true, "Animacao PROCEDURAL '" .. nm .. "' (Motor6D). Atencao: so VOCE ve; nao e um AnimationTrack."
end

-- animacoes de objeto/UI via TweenService (reais, locais)
function Anim.tween(inst, props, secs, style, dir, repeatCount, reverse)
	local st = Enum.EasingStyle[style or "Quad"] or Enum.EasingStyle.Quad
	local dr = Enum.EasingDirection[dir or "Out"] or Enum.EasingDirection.Out
	local tw = TweenService:Create(inst, TweenInfo.new(secs or 0.5, st, dr, repeatCount or 0, reverse or false), props)
	tw:Play()
	return tw
end
function Anim.spin(inst, dps)
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		if not inst.Parent then c:Disconnect() return end
		local cf = (inst:IsA("Model") and inst:GetPivot() or inst.CFrame) * CFrame.Angles(0, rad((dps or 90) * dt), 0)
		if inst:IsA("Model") then inst:PivotTo(cf) else inst.CFrame = cf end
	end)
	Anim._loops[#Anim._loops + 1] = c
	return c
end
function Anim.bob(inst, amp, speed)
	local base = inst:IsA("Model") and inst:GetPivot() or inst.CFrame
	local t0 = os.clock()
	local c
	c = RunService.Heartbeat:Connect(function()
		if not inst.Parent then c:Disconnect() return end
		local cf = base + V3(0, math.sin((os.clock() - t0) * (speed or 2)) * (amp or 1), 0)
		if inst:IsA("Model") then inst:PivotTo(cf) else inst.CFrame = cf end
	end)
	Anim._loops[#Anim._loops + 1] = c
	return c
end
function Anim.stopAll()
	for _, c in ipairs(Anim._loops) do pcall(function() c:Disconnect() end) end
	Anim._loops = {}
	Anim.stop()
end
track(function() Anim.stopAll() end)


-- ========================= IA: API + CHAT + EXECUTOR LOCAL =========================
local AI = {key=nil, busy=false, history={}, endpoint="https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent", model="gemini-2.5-flash"}
local function getRequest()
    return (typeof(request)=="function" and request)
        or (syn and syn.request)
        or (http and http.request)
        or (http_request)
end

local function apiCall(messages)
    local req=getRequest()
    if not req then return nil,"Este executor nao disponibilizou uma funcao HTTP compativel." end

    -- Gemini usa x-goog-api-key e o formato nativo generateContent.
    -- Nao usar Authorization: Bearer para chaves comuns do Google AI Studio.
    local systemText=""
    local contents={}
    for _,m in ipairs(messages or {}) do
        if m.role=="system" then
            systemText=systemText..tostring(m.content or "")
        else
            local role=(m.role=="assistant") and "model" or "user"
            table.insert(contents,{role=role,parts={{text=tostring(m.content or "")}}})
        end
    end
    if #contents==0 then
        table.insert(contents,{role="user",parts={{text="Responda com JSON."}}})
    end
    local payload={contents=contents,generationConfig={temperature=0.25,responseMimeType="application/json"}}
    if systemText~="" then payload.systemInstruction={parts={{text=systemText}}} end

    local ok,res=pcall(req,{
        Url=AI.endpoint, Method="POST",
        Headers={ ["Content-Type"]="application/json", ["x-goog-api-key"]=AI.key },
        Body=HttpService:JSONEncode(payload)
    })
    if not ok then return nil,"Falha HTTP: "..tostring(res) end
    local body=res and (res.Body or res.body)
    local status=res and (res.StatusCode or res.Status)
    if not body then return nil,"Resposta HTTP vazia ("..tostring(status)..")." end
    local decodedOk,decoded=pcall(function() return HttpService:JSONDecode(body) end)
    if not decodedOk then return nil,"Resposta da API invalida: "..tostring(body):sub(1,300) end
    if status and tonumber(status)>=400 then
        local msg=decoded.error and (decoded.error.message or decoded.error) or body
        return nil,"Gemini HTTP "..tostring(status)..": "..tostring(msg)
    end
    local parts=decoded.candidates and decoded.candidates[1] and decoded.candidates[1].content and decoded.candidates[1].content.parts
    local chunks={}
    for _,part in ipairs(parts or {}) do
        if type(part.text)=="string" then table.insert(chunks,part.text) end
    end
    local content=table.concat(chunks,"\n")
    if content=="" then
        local reason=decoded.promptFeedback and decoded.promptFeedback.blockReason
        return nil,"Gemini nao retornou texto. Motivo: "..tostring(reason or "resposta vazia")
    end
    return content
end

local SYSTEM_PROMPT=[[
Voce e Roblox AI Builder, assistente de criacao de experiencias Roblox.
IMPORTANTE: esta integracao executa apenas criacoes locais no cliente, nao edita o arquivo do Studio nem publica jogos.
Responda SEMPRE com um unico JSON valido, sem markdown, no formato:
{"message":"explicacao curta em portugues","actions":[{"type":"part","name":"Nome","shape":"Block","position":[0,5,0],"size":[4,1,4],"color":"#RRGGBB","material":"Concrete"}]}
Tipos permitidos: part, house, building, tree, car, road, pool, decor.
Para objetos simples use type part e informe name, position, size, color, material.
Para construcoes use type house/building/tree/car/road/pool/decor e position.
No maximo 35 actions por resposta. Use coordenadas moderadas perto da origem. Nunca retorne codigo Luau para executar.
Se o pedido nao for de construcao, retorne actions vazias e explique a limitacao.
]]

local function executeActions(actions)
    if type(actions)~="table" then return 0 end
    local made=0
    for i,a in ipairs(actions) do
        if i>35 then break end
        if type(a)=="table" then
            local pos=v3(a.position or {0,5,0})
            local ok=pcall(function()
                local kind=tostring(a.type or "part"):lower()
                if kind=="part" then
                    local model=B.new(a.name or "AI_Object",pos,10)
                    local shape=a.shape=="Ball" and "Ball" or (a.shape=="Cylinder" and "Cylinder" or "Block")
                    local part=model:box(V3(0,0,0),v3(a.size or {4,1,4}),a.color or "#A0A0A0",a.material or "SmoothPlastic",{name=a.name or "Part"})
                    if shape~="Block" then part.Shape=Enum.PartType[shape] end
                else
                    local model=B.new(a.name or kind,pos,20)
                    local opts={name=a.name,at=pos,width=a.width or 18,height=a.height or 10,depth=a.depth or 14,length=a.length or 50}
                    if kind=="house" then Gen.house(model,opts)
                    elseif kind=="building" then Gen.building(model,opts)
                    elseif kind=="tree" then Gen.tree(model,opts)
                    elseif kind=="car" then Gen.car(model,opts)
                    elseif kind=="road" then Gen.road(model,opts)
                    elseif kind=="pool" then Gen.pool(model,opts)
                    elseif kind=="decor" then Gen.decor(model,opts)
                    end
                end
            end)
            if ok then made=made+1 end
        end
        if i%5==0 then task.wait() end
    end
    return made
end

-- Interface responsiva de conversa
local gui=Instance.new("ScreenGui")
gui.Name="RobloxAIBuilder"
gui.ResetOnSpawn=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.DisplayOrder=999
mountGui(gui)

local main=Instance.new("Frame")
main.Name="Main"; main.Size=UDim2.new(0,390,0,490); main.Position=UDim2.new(.5,-195,.5,-245)
main.BackgroundColor3=C3(19,21,29); main.BorderSizePixel=0; main.Parent=gui
Instance.new("UICorner",main).CornerRadius=UDim.new(0,14)
local stroke=Instance.new("UIStroke",main); stroke.Color=C3(65,73,95); stroke.Transparency=.2
local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,48); header.BackgroundColor3=C3(29,33,45); header.BorderSizePixel=0; header.Parent=main
Instance.new("UICorner",header).CornerRadius=UDim.new(0,14)
local title=Instance.new("TextLabel"); title.BackgroundTransparency=1; title.Size=UDim2.new(1,-90,1,0); title.Position=UDim2.fromOffset(15,0); title.Font=Enum.Font.GothamBold; title.Text="ROBLOX AI BUILDER"; title.TextColor3=C3(240,243,250); title.TextSize=14; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=header
local close=Instance.new("TextButton"); close.Size=UDim2.fromOffset(34,30); close.Position=UDim2.new(1,-42,0,9); close.Text="×"; close.TextSize=22; close.Font=Enum.Font.Gotham; close.TextColor3=C3(255,255,255); close.BackgroundColor3=C3(155,55,65); close.BorderSizePixel=0; close.Parent=header; Instance.new("UICorner",close).CornerRadius=UDim.new(0,8)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local status=Instance.new("TextLabel"); status.BackgroundTransparency=1; status.Position=UDim2.fromOffset(14,54); status.Size=UDim2.new(1,-28,0,20); status.Font=Enum.Font.Gotham; status.Text="API desconectada • cole sua chave"; status.TextColor3=C3(160,168,185); status.TextSize=11; status.TextXAlignment=Enum.TextXAlignment.Left; status.Parent=main
local keyBox=Instance.new("TextBox"); keyBox.Position=UDim2.fromOffset(14,80); keyBox.Size=UDim2.new(1,-112,0,36); keyBox.PlaceholderText="Cole sua chave API"; keyBox.Text=""; keyBox.ClearTextOnFocus=false; keyBox.Font=Enum.Font.Gotham; keyBox.TextSize=12; keyBox.TextColor3=C3(240,240,245); keyBox.PlaceholderColor3=C3(130,135,150); keyBox.BackgroundColor3=C3(34,38,51); keyBox.BorderSizePixel=0; keyBox.Parent=main; Instance.new("UICorner",keyBox).CornerRadius=UDim.new(0,8)
local connect=Instance.new("TextButton"); connect.Position=UDim2.new(1,-90,0,80); connect.Size=UDim2.fromOffset(76,36); connect.Text="Conectar"; connect.Font=Enum.Font.GothamBold; connect.TextSize=11; connect.TextColor3=C3(255,255,255); connect.BackgroundColor3=C3(65,105,220); connect.BorderSizePixel=0; connect.Parent=main; Instance.new("UICorner",connect).CornerRadius=UDim.new(0,8)
local log=Instance.new("ScrollingFrame"); log.Position=UDim2.fromOffset(14,126); log.Size=UDim2.new(1,-28,1,-190); log.BackgroundColor3=C3(25,28,38); log.BorderSizePixel=0; log.ScrollBarThickness=3; log.AutomaticCanvasSize=Enum.AutomaticSize.Y; log.CanvasSize=UDim2.new(); log.Parent=main; Instance.new("UICorner",log).CornerRadius=UDim.new(0,9)
local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,7); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=log
local padding=Instance.new("UIPadding"); padding.PaddingTop=UDim.new(0,9); padding.PaddingBottom=UDim.new(0,9); padding.PaddingLeft=UDim.new(0,9); padding.PaddingRight=UDim.new(0,9); padding.Parent=log
local input=Instance.new("TextBox"); input.Position=UDim2.new(0,14,1,-53); input.Size=UDim2.new(1,-94,0,39); input.PlaceholderText="Descreva o que deseja criar..."; input.Text=""; input.ClearTextOnFocus=false; input.MultiLine=true; input.TextWrapped=true; input.Font=Enum.Font.Gotham; input.TextSize=12; input.TextColor3=C3(240,240,245); input.PlaceholderColor3=C3(130,135,150); input.BackgroundColor3=C3(34,38,51); input.BorderSizePixel=0; input.Parent=main; Instance.new("UICorner",input).CornerRadius=UDim.new(0,8)
local send=Instance.new("TextButton"); send.Position=UDim2.new(1,-70,1,-53); send.Size=UDim2.fromOffset(56,39); send.Text="Enviar"; send.Font=Enum.Font.GothamBold; send.TextSize=11; send.TextColor3=C3(255,255,255); send.BackgroundColor3=C3(65,105,220); send.BorderSizePixel=0; send.Parent=main; Instance.new("UICorner",send).CornerRadius=UDim.new(0,8)

local function addMessage(who,msg,color)
    local lab=Instance.new("TextLabel"); lab.BackgroundColor3=who=="Voce" and C3(43,53,76) or C3(35,40,53); lab.BorderSizePixel=0; lab.Size=UDim2.new(1,-2,0,0); lab.AutomaticSize=Enum.AutomaticSize.Y; lab.Font=Enum.Font.Gotham; lab.TextSize=12; lab.TextWrapped=true; lab.TextXAlignment=Enum.TextXAlignment.Left; lab.TextYAlignment=Enum.TextYAlignment.Top; lab.TextColor3=color or C3(230,234,243); lab.Text="  "..who..": "..tostring(msg); lab.Parent=log; Instance.new("UICorner",lab).CornerRadius=UDim.new(0,8)
    local pad=Instance.new("UIPadding",lab); pad.PaddingTop=UDim.new(0,8); pad.PaddingBottom=UDim.new(0,8); pad.PaddingLeft=UDim.new(0,7); pad.PaddingRight=UDim.new(0,7)
    task.defer(function() log.CanvasPosition=Vector2.new(0,math.max(0,layout.AbsoluteContentSize.Y)) end)
end
addMessage("Sistema","Conecte sua chave Gemini API para começar. A criacao e local no cliente.",C3(180,190,210))

connect.MouseButton1Click:Connect(function()
    local k=keyBox.Text:gsub("%s+","")
    if #k<10 then status.Text="Chave parece invalida."; status.TextColor3=C3(240,100,110); return end
    AI.key=k; status.Text="Chave configurada nesta sessao."; status.TextColor3=C3(90,210,150)
    addMessage("Sistema","Chave Gemini configurada. A chave fica apenas na memoria desta sessao.")
end)

local function sendPrompt()
    if AI.busy then return end
    if not AI.key then status.Text="Conecte a chave API primeiro."; return end
    local prompt=input.Text:gsub("^%s+",""):gsub("%s+$","")
    if prompt=="" then return end
    input.Text=""; AI.busy=true; send.Text="..."; status.Text="Pensando..."
    addMessage("Voce",prompt)
    table.insert(AI.history,{role="user",content=prompt})
    local messages={{role="system",content=SYSTEM_PROMPT}}
    local first=math.max(1,#AI.history-11)
    for i=first,#AI.history do table.insert(messages,AI.history[i]) end
    task.spawn(function()
        local content,err=apiCall(messages)
        if not content then
            addMessage("Erro",err,C3(255,125,130)); status.Text="Falha na API"; table.remove(AI.history,#AI.history)
        else
            local decodedOk,data=pcall(function() return HttpService:JSONDecode(content) end)
            if not decodedOk or type(data)~="table" then
                addMessage("IA","A resposta nao veio no formato JSON esperado. Tente novamente.",C3(240,200,120))
                table.insert(AI.history,{role="assistant",content=content})
            else
                addMessage("IA",data.message or "Plano recebido.")
                local count=executeActions(data.actions or {})
                if count>0 then addMessage("Sistema",tostring(count).." operacao(oes) local(is) executada(s).",C3(100,220,160)) end
                table.insert(AI.history,{role="assistant",content=content})
            end
        end
        AI.busy=false; send.Text="Enviar"; status.Text="Pronto."
    end)
end
send.MouseButton1Click:Connect(sendPrompt)
input.FocusLost:Connect(function(enter) if enter then sendPrompt() end end)

-- Arrastar janela no celular/PC
do
    local dragging,dragStart,startPos=false,nil,nil
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=inp.Position; startPos=main.Position end
    end)
    UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType==Enum.UserInputType.MouseMovement or inp.UserInputType==Enum.UserInputType.Touch) then
            local d=inp.Position-dragStart
            main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then dragging=false end
    end)
end

print("[Roblox AI Builder] Interface carregada. Conecte sua chave API.")
