--[[
  IA Studio Lite v2
  Foto: tire um print, renomeie para foto.png ou foto.jpg,
     coloque na pasta Delta/Workspace, toque em Foto e depois em Enviar.
  Corrigir: conserta o último erro.
  Digite "tira tudo" para apagar o que foi criado.
  Comandos: /limpar  /esquecer  /memoria  /furacao
]]

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local LogService = game:GetService("LogService")
local CoreGui = game:GetService("CoreGui")

local MODEL = "claude-sonnet-5-5"
local API_URL = "https://api.anthropic.com/v1/messages"
local GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/"
local GEMINI_MODEL = "gemini-3.5-flash-lite"
local FILE = "IA_StudioLite.json"
local MAX_HISTORY = 20
local MAX_FIXES = 2 -- tentativas automáticas de correção (cada uma gasta API)

local req = (syn and syn.request) or (http and http.request) or http_request or request
if not req then warn("Seu executor não tem função de request.") return end

local host = (gethui and gethui()) or CoreGui
pcall(function()
	local old = host:FindFirstChild("IAStudioLite")
	if old then old:Destroy() end
end)

-- ===== Memória =====
local state = { apiKey = "", history = {}, memory = {} }
pcall(function()
	if isfile and isfile(FILE) then
		local d = HttpService:JSONDecode(readfile(FILE))
		state.apiKey = d.apiKey or ""
		state.history = d.history or {}
		state.memory = d.memory or {}
	end
end)
local function save()
	pcall(function() writefile(FILE, HttpService:JSONEncode(state)) end)
end

-- ===== UI (azul, preto e cinza) =====
local C = {
	bg = Color3.fromRGB(10, 11, 14), panel = Color3.fromRGB(34, 37, 44),
	blue = Color3.fromRGB(37, 110, 235), ai = Color3.fromRGB(46, 50, 60),
	text = Color3.fromRGB(236, 240, 248), sub = Color3.fromRGB(140, 148, 162),
	err = Color3.fromRGB(150, 50, 60),
}
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, p) end
local function pad(p, n)
	local d = UDim.new(0, n)
	new("UIPadding", { PaddingTop = d, PaddingBottom = d, PaddingLeft = d, PaddingRight = d }, p)
end
local function button(text, size, pos, color, parent)
	local b = new("TextButton", { Text = text, Size = size, Position = pos, BackgroundColor3 = color,
		TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0 }, parent)
	corner(b)
	return b
end

local gui = new("ScreenGui", { Name = "IAStudioLite", ResetOnSpawn = false, DisplayOrder = 999 }, host)
local camera = workspace.CurrentCamera
local H = math.min(440, camera.ViewportSize.Y - 70) -- cabe na tela do celular

local main = new("Frame", { Size = UDim2.fromOffset(340, H), Position = UDim2.new(0.5, -170, 0.5, -H / 2),
	BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, gui)
corner(main, 16)
new("UIStroke", { Color = C.blue, Thickness = 1.5 }, main)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(20, 30, 54), C.bg) }, main)

local header = new("TextLabel", { Size = UDim2.new(1, -180, 0, 34), Position = UDim2.fromOffset(12, 4),
	BackgroundTransparency = 1, Text = "IA Studio Lite", Font = Enum.Font.GothamBold, TextSize = 16,
	TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left }, main)
local fixBtn = button("Corrigir", UDim2.fromOffset(64, 28), UDim2.new(1, -108, 0, 7), C.panel, main)
local jogosBtn = button("Jogos", UDim2.fromOffset(56, 28), UDim2.new(1, -168, 0, 7), C.blue, main)
local minBtn = button("–", UDim2.fromOffset(32, 28), UDim2.new(1, -40, 0, 7), C.panel, main)

do -- arrastar
	local drag, startPos, startInput
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, startPos, startInput = i, main.Position, i.Position
		end
	end)
	local c1 = UIS.InputChanged:Connect(function(i)
		if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	local c2 = UIS.InputEnded:Connect(function(i)
		if i == drag or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
	end)
	gui.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
end

local body = new("Frame", { Size = UDim2.new(1, -20, 1, -48), Position = UDim2.fromOffset(10, 40),
	BackgroundTransparency = 1 }, main)
local keyBox = new("TextBox", { Size = UDim2.new(1, -64, 0, 28), BackgroundColor3 = C.panel,
	PlaceholderText = "Chave API (Claude ou Gemini)", PlaceholderColor3 = C.sub,
	Text = state.apiKey ~= "" and "••••••••••" or "", TextColor3 = C.text, Font = Enum.Font.Gotham,
	TextSize = 12 }, body)
corner(keyBox, 8)
local keyBtn = button("Salvar", UDim2.fromOffset(58, 28), UDim2.new(1, -58, 0, 0), C.blue, body)

local scroll = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -86), Position = UDim2.fromOffset(0, 34),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y }, body)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

local photoBtn = button("Foto", UDim2.fromOffset(40, 44), UDim2.new(0, 0, 1, -44), C.panel, body)
local input = new("TextBox", { Size = UDim2.new(1, -110, 0, 44), Position = UDim2.new(0, 46, 1, -44),
	BackgroundColor3 = C.panel, PlaceholderText = "Peça qualquer coisa...", PlaceholderColor3 = C.sub,
	Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true,
	MultiLine = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top }, body)
corner(input)
pad(input, 6)
local send = button("Enviar", UDim2.fromOffset(58, 44), UDim2.new(1, -58, 1, -44), C.blue, body)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	minBtn.Text = minimized and "+" or "–"
	TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Quint),
		{ Size = UDim2.fromOffset(340, minimized and 44 or H) }):Play()
end)

local order = 0
local function addMessage(text, color, right)
	order += 1
	local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = order }, scroll)
	local b = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = color,
		Text = text:sub(1, 3000), TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 13,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0),
		BackgroundTransparency = 1, TextTransparency = 1 }, wrap)
	corner(b, 12)
	pad(b, 8)
	new("UISizeConstraint", { MaxSize = Vector2.new(260, math.huge) }, b)
	TweenService:Create(b, TweenInfo.new(0.3), { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
	task.delay(0.1, function() scroll.CanvasPosition = Vector2.new(0, 1e6) end)
	return b
end

-- ===== Foto =====
local function base64(data)
	local enc = (crypt and (crypt.base64encode or (crypt.base64 and crypt.base64.encode))) or base64_encode
	if enc then return enc(data) end
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local out = {}
	for i = 1, #data, 3 do
		local a, b, c = data:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		local function ch(shift)
			local x = math.floor(n / 2 ^ shift) % 64 + 1
			return abc:sub(x, x)
		end
		table.insert(out, ch(18) .. ch(12) .. (b and ch(6) or "=") .. (c and ch(0) or "="))
		if i % 30000 == 1 then task.wait() end
	end
	return table.concat(out)
end

local photo
photoBtn.MouseButton1Click:Connect(function()
	for _, name in ipairs({ "foto.png", "foto.jpg", "foto.jpeg" }) do
		if isfile and isfile(name) then
			local raw = readfile(name)
			if #raw > 3500000 then
				addMessage("Foto muito grande. Recorte ou diminua (máx. 3,5 MB).", C.err)
				return
			end
			photo = { mime = raw:sub(1, 4) == "\137PNG" and "image/png" or "image/jpeg", data = base64(raw) }
			photoBtn.BackgroundColor3 = C.blue
			addMessage("Foto " .. name .. " anexada. Escreva e toque em Enviar.", C.panel)
			return
		end
	end
	addMessage("Não achei foto.png/foto.jpg na pasta Delta/Workspace.", C.err)
end)

-- ===== Controle do que foi criado =====
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local created = {}
local function containers()
	return { workspace, player:WaitForChild("PlayerGui"), game:GetService("Lighting"), game:GetService("SoundService") }
end
local function snapshot()
	local set = {}
	for _, c in ipairs(containers()) do
		for _, o in ipairs(c:GetChildren()) do set[o] = true end
	end
	return set
end
local function track(before)
	for o in pairs(snapshot()) do
		if not before[o] and not Players:GetPlayerFromCharacter(o) then created[o] = true end
	end
end
local function removeAll()
	for _, c in ipairs(containers()) do
		for _, o in ipairs(c:GetChildren()) do
			if o.Name:sub(1, 3) == "IA_" then created[o] = true end
		end
	end
	local n = 0
	for o in pairs(created) do
		if o.Parent and pcall(o.Destroy, o) then n += 1 end
	end
	created = {}
	return n
end

-- ===== Ferramentas 3D =====
local IA3D = {}
function IA3D.elipsoide(pai, cf, tamanho, cor, material)
	local p = new("Part", { Anchored = true, CanCollide = false, Size = tamanho, CFrame = cf, Color = cor,
		Material = material or Enum.Material.SmoothPlastic }, pai)
	new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
	return p
end
-- corpo curvo e liso: pontos = {Vector3,...}, raios = {número,...}
function IA3D.tubo(pai, pontos, raios, cor, material)
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local r1, r2 = raios[i], raios[i + 1]
		local passos = math.clamp(math.ceil((b - a).Magnitude / math.max(math.min(r1, r2) * 0.35, 0.1)), 1, 20)
		for k = 0, passos do
			local t = k / passos
			local d = (r1 + (r2 - r1) * t) * 2
			IA3D.elipsoide(pai, CFrame.new(a:Lerp(b, t)), Vector3.new(d, d, d), cor, material)
		end
	end
end
;(getgenv and getgenv() or _G).IA3D = IA3D

-- ===== Furacão pronto =====
local function tornado()
	local old = workspace:FindFirstChild("IA_furacao")
	if old then old:Destroy() return false end
	local char = game:GetService("Players").LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local center = root and (root.Position + root.CFrame.LookVector * 90 - Vector3.new(0, 3, 0)) or Vector3.new(0, 0, 0)
	local folder = new("Folder", { Name = "IA_furacao" }, workspace)
	local items = {}
	local function part(props)
		props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery = true, false, false, false
		return new("Part", props, folder)
	end
	for layer = 0, 15 do
		local t = layer / 15
		local gray = 75 + t * 70
		for k = 1, 3 do
			local p = part({ Size = Vector3.new(1, 1, 1), Transparency = 1 })
			new("ParticleEmitter", {
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Color = ColorSequence.new(Color3.fromRGB(gray, gray, gray + 8)),
				Size = NumberSequence.new(4 + t * 14),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 1) }),
				Lifetime = NumberRange.new(0.8, 1.3), Rate = 10, Speed = NumberRange.new(1, 3),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
				LightInfluence = 1,
			}, p)
			table.insert(items, { p = p, r = 3 + t ^ 1.6 * 28, y = t * 75, a = k * 2.094 + layer * 0.6,
				w = 5 - t * 3, t = t })
		end
	end
	for _ = 1, 60 do
		local t = math.random() ^ 2
		local p = part({ Size = Vector3.new(math.random(5, 25), math.random(3, 12), math.random(5, 20)) / 10,
			Color = Color3.fromRGB(95, 75, 55), Material = Enum.Material.Wood })
		table.insert(items, { p = p, r = 6 + t * 34 + math.random(0, 6), y = t * 60 + 1, a = math.random() * 6.28,
			w = 2 + math.random() * 2, t = t, spin = true })
	end
	local clock = 0
	local conn
	conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() return end
		clock += dt
		for _, d in ipairs(items) do
			d.a += d.w * dt
			local sway = Vector3.new(math.sin(clock * 0.8 + d.t * 3), 0, math.cos(clock * 0.6 + d.t * 2)) * d.t * 9
			local cf = CFrame.new(center + sway + Vector3.new(math.cos(d.a) * d.r, d.y, math.sin(d.a) * d.r))
			if d.spin then cf *= CFrame.Angles(clock * 3, d.a, clock * 2) end
			d.p.CFrame = cf
		end
	end)
	return true
end

-- ===== UI Stud =====
local IAUI = {}
function IAUI.tela(nome)
	return new("ScreenGui", { Name = nome, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 1000 }, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
end
-- w e h em pixels; devolve o quadro com textura de studs
function IAUI.painel(pai, pos, w, h, cor)
	local f = new("Frame", { Position = pos, Size = UDim2.fromOffset(w, h), BackgroundColor3 = cor, ClipsDescendants = true }, pai)
	corner(f, 6)
	new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 3 }, f)
	for x = 4, w - 14, 18 do
		for y = 4, h - 14, 18 do
			local s = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(11, 11), ZIndex = 0,
				BackgroundColor3 = cor:Lerp(Color3.new(1, 1, 1), 0.18) }, f)
			corner(s, 6)
			new("UIStroke", { Color = cor:Lerp(Color3.new(0, 0, 0), 0.3), Thickness = 1 }, s)
		end
	end
	return f
end
function IAUI.texto(pai, texto, tam)
	return new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = texto, ZIndex = 2,
		Font = Enum.Font.FredokaOne, TextSize = tam or 18, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0,
		TextWrapped = true }, pai)
end
function IAUI.botao(pai, texto, pos, w, h, cor, cb)
	local f = IAUI.painel(pai, pos, w, h, cor)
	local l = IAUI.texto(f, texto, 16)
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, f)
	if cb then b.Activated:Connect(cb) end
	return b, l
end
;(getgenv and getgenv() or _G).IAUI = IAUI

-- ===== Boneco animado =====
function IA3D.lutador(pai, cor)
	local pele, escuro = Color3.fromRGB(235, 190, 150), Color3.fromRGB(30, 30, 35)
	local function p(tam, c)
		local o = new("Part", { Anchored = true, CanCollide = false, Size = tam, Color = c, Material = Enum.Material.SmoothPlastic }, pai)
		new("SpecialMesh", { MeshType = Enum.MeshType.Head, Scale = Vector3.new(1.25, 1.1, 1.25) }, o)
		return o
	end
	local b = { tronco = p(Vector3.new(1.8, 2, 1), cor), cabeca = p(Vector3.new(1.3, 1.3, 1.3), pele),
		faixa = p(Vector3.new(1.4, 0.3, 1.4), cor), cinto = p(Vector3.new(1.85, 0.35, 1.05), escuro), bracos = {}, pernas = {} }
	for i = 1, 2 do
		b.bracos[i] = { p(Vector3.new(0.6, 1.9, 0.6), pele), p(Vector3.new(0.85, 0.85, 0.85), cor) }
		b.pernas[i] = { p(Vector3.new(0.75, 2, 0.75), escuro), p(Vector3.new(0.85, 0.6, 1.2), cor) }
	end
	-- cf: centro do tronco; a = {be, bd, pe, pd, giro} em radianos (positivo vai para a frente)
	function b.pose(cf, a)
		local t = cf * CFrame.Angles(0, a.giro or 0, 0)
		b.tronco.CFrame = t
		b.cinto.CFrame = t * CFrame.new(0, -0.9, 0)
		b.cabeca.CFrame = t * CFrame.new(0, 1.7, 0)
		b.faixa.CFrame = t * CFrame.new(0, 2, 0)
		for i, lado in ipairs({ -1, 1 }) do
			local ombro = t * CFrame.new(lado * 1.2, 0.8, 0) * CFrame.Angles(i == 1 and a.be or a.bd, 0, 0)
			b.bracos[i][1].CFrame = ombro * CFrame.new(0, -0.8, 0)
			b.bracos[i][2].CFrame = ombro * CFrame.new(0, -1.85, 0)
			local quadril = cf * CFrame.new(lado * 0.5, -1, 0) * CFrame.Angles(i == 1 and a.pe or a.pd, 0, 0)
			b.pernas[i][1].CFrame = quadril * CFrame.new(0, -1, 0)
			b.pernas[i][2].CFrame = quadril * CFrame.new(0, -1.8, -0.2)
		end
	end
	return b
end

local RunService = game:GetService("RunService")
local function burst(pai, pos, cor, n)
	local a = new("Part", { Anchored = true, CanCollide = false, Transparency = 1, Position = pos, Size = Vector3.one }, pai)
	local e = new("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 0,
		Color = ColorSequence.new(cor), LightEmission = 1, Lifetime = NumberRange.new(0.2, 0.5),
		Speed = NumberRange.new(8, 20), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(1, 0) }, a)
	e:Emit(n)
	task.delay(0.6, function() a:Destroy() end)
end

local function abrirJogo(nome)
	for _, n in ipairs({ "IA_jogo" }) do
		local o = workspace:FindFirstChild(n)
		if o then o:Destroy() task.wait(0.1) end
	end
	local folder = new("Folder", { Name = "IA_jogo" }, workspace)
	local ui = IAUI.tela("IA_" .. nome)
	gui.Enabled = false
	local function fechar() folder:Destroy() end
	folder.AncestryChanged:Connect(function()
		if not folder.Parent then ui:Destroy() gui.Enabled = true end
	end)
	ui.Destroying:Connect(function() if folder.Parent then folder:Destroy() end end)
	return folder, ui, fechar
end

-- ===== Jogo 1: Luta (melhor de 3) =====
local function luta()
	local folder, ui, fechar = abrirJogo("luta")
	local Y = 500
	local function bloco(tam, pos, cor, mat)
		return new("Part", { Anchored = true, Size = tam, Position = pos, Color = cor, Material = mat or Enum.Material.Plastic,
			TopSurface = Enum.SurfaceType.Studs }, folder)
	end
	bloco(Vector3.new(44, 2, 12), Vector3.new(0, Y - 1, 0), Color3.fromRGB(70, 74, 85))
	bloco(Vector3.new(60, 30, 1), Vector3.new(0, Y + 12, -10), Color3.fromRGB(18, 24, 48))
	for x = -20, 20, 10 do bloco(Vector3.new(1, 14, 1), Vector3.new(x, Y + 7, -8), Color3.fromRGB(40, 130, 255), Enum.Material.Neon) end

	local function criar(x, cor) return { x = x, vida = 100, energia = 0, acao = "parado", t = 0, combo = 0, ult = 0, vitorias = 0, boneco = IA3D.lutador(folder, cor) } end
	local eu, cpu = criar(-6, Color3.fromRGB(35, 110, 240)), criar(6, Color3.fromRGB(215, 50, 55))
	local golpes = { soco = { 0.3, 0.12, 4, 6 }, chute = { 0.5, 0.22, 4.8, 11 }, especial = { 0.8, 0.35, 14, 25 } } -- duração, impacto, alcance, dano

	local hpE = IAUI.painel(ui, UDim2.new(0, 70, 0, 50), 220, 30, Color3.fromRGB(35, 110, 240))
	local hpC = IAUI.painel(ui, UDim2.new(1, -290, 0, 50), 220, 30, Color3.fromRGB(215, 50, 55))
	local tE, tC = IAUI.texto(hpE, ""), IAUI.texto(hpC, "")
	local aviso = IAUI.texto(ui, "LUTEM!", 40)
	aviso.Size = UDim2.new(1, 0, 0, 80) aviso.Position = UDim2.new(0, 0, 0.18, 0)

	local segurando = {}
	local function agir(f, nome)
		if f.acao ~= "parado" and f.acao ~= "andar" then return end
		if nome == "especial" then
			if f.energia < 100 then return end
			f.energia = 0
		end
		f.acao, f.t, f.acertou = nome, 0, false
	end
	local function btn(txt, pos, cor, chave)
		local b = IAUI.botao(ui, txt, pos, 76, 52, cor)
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				segurando[chave] = true
				if golpes[chave] then agir(eu, chave) end
			end
		end)
		b.InputEnded:Connect(function() segurando[chave] = false end)
	end
	local cinza, azul = Color3.fromRGB(80, 86, 100), Color3.fromRGB(35, 110, 240)
	btn("<", UDim2.new(0, 20, 1, -70), cinza, "esq")
	btn(">", UDim2.new(0, 104, 1, -70), cinza, "dir")
	btn("Soco", UDim2.new(1, -180, 1, -132), azul, "soco")
	btn("Chute", UDim2.new(1, -96, 1, -132), azul, "chute")
	btn("Defesa", UDim2.new(1, -180, 1, -70), cinza, "defesa")
	btn("Especial", UDim2.new(1, -96, 1, -70), Color3.fromRGB(20, 20, 26), "especial")
	IAUI.botao(ui, "Sair", UDim2.new(0.5, -35, 0, 90), 70, 32, cinza, fechar)

	local cam = workspace.CurrentCamera
	local tipoCam = cam.CameraType
	local pausa, relogio, conn = 0, 0, nil
	local function golpear(a, b)
		local g = golpes[a.acao]
		if not g or a.acertou or a.t < g[2] then return end
		a.acertou = true
		if math.abs(a.x - b.x) > g[3] then return end
		local dano = g[4]
		local bloqueou = b.acao == "defesa"
		if bloqueou then dano = dano * 0.2 else
			a.combo = (relogio - a.ult < 0.8) and a.combo + 1 or 1
			a.ult = relogio
			if a.combo % 3 == 0 then dano *= 1.6 b.x += a.x < b.x and 2 or -2 end
			b.acao, b.t = "dor", 0
		end
		b.vida = math.max(0, b.vida - dano)
		a.energia = math.min(100, a.energia + 14)
		burst(folder, Vector3.new(b.x, Y + 4, 0), bloqueou and Color3.fromRGB(120, 180, 255) or Color3.fromRGB(255, 190, 60), a.acao == "especial" and 80 or 18)
	end
	local function desenhar(f, outro)
		local dir = f.x < outro.x and 1 or -1
		local pos = Vector3.new(f.x, Y + 3, 0)
		local cf = CFrame.lookAt(pos, pos + Vector3.new(dir, 0, 0))
		local respira = math.sin(relogio * 3) * 0.1
		local a = { be = 1 + respira, bd = 0.8 - respira, pe = 0.25, pd = -0.25, giro = -0.3 }
		local g = golpes[f.acao]
		local s = g and math.sin(math.pi * math.min(f.t / g[1], 1)) or 0
		if f.acao == "andar" then a.pe = math.sin(relogio * 10) * 0.6 a.pd = -a.pe
		elseif f.acao == "soco" then a.bd = 0.8 + 0.9 * s a.giro = -0.3 + 0.8 * s cf += cf.LookVector * s * 0.6
		elseif f.acao == "chute" then a.pd = 1.8 * s a.be = 0.3 cf *= CFrame.Angles(0.35 * s, 0, 0)
		elseif f.acao == "especial" then a.be, a.bd, a.giro = 1.6 * s, 1.6 * s, 0
		elseif f.acao == "defesa" then a.be, a.bd = 2.3, 2.3
		elseif f.acao == "dor" then cf *= CFrame.Angles(0.3, 0, 0)
		elseif f.acao == "ko" then cf = cf * CFrame.new(0, -2.5, 0) * CFrame.Angles(math.min(f.t * 3, 1.5), 0, 0) * CFrame.new(0, 1, 0) end
		f.boneco.pose(cf, a)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() cam.CameraType = tipoCam return end
		relogio += dt
		eu.t += dt cpu.t += dt
		if pausa > 0 then
			pausa -= dt
			if pausa <= 0 then
				if eu.vitorias == 2 or cpu.vitorias == 2 then eu.vitorias, cpu.vitorias = 0, 0 end
				for _, f in ipairs({ eu, cpu }) do f.vida, f.acao, f.energia = 100, "parado", 0 end
				eu.x, cpu.x, aviso.Text = -6, 6, ""
			end
		else
			if relogio > 1.5 then aviso.Text = "" end
			for _, f in ipairs({ eu, cpu }) do
				local g = golpes[f.acao]
				if (g and f.t > g[1]) or (f.acao == "dor" and f.t > 0.25) then f.acao = "parado" end
			end
			if eu.acao == "parado" or eu.acao == "andar" or eu.acao == "defesa" then
				local m = (segurando.dir and 1 or 0) - (segurando.esq and 1 or 0)
				eu.acao = segurando.defesa and "defesa" or (m ~= 0 and "andar" or "parado")
				if eu.acao == "andar" then eu.x += m * 9 * dt end
			end
			-- adversário
			local dist = math.abs(eu.x - cpu.x)
			if cpu.acao == "defesa" and cpu.t > 0.5 then cpu.acao = "parado" end
			if cpu.acao == "parado" or cpu.acao == "andar" then
				if cpu.energia >= 100 and dist < 12 then agir(cpu, "especial")
				elseif dist > 3.8 then cpu.acao = "andar" cpu.x += (eu.x > cpu.x and 1 or -1) * 6 * dt
				else
					cpu.acao = "parado"
					local r = math.random()
					if r < dt * 1.6 then agir(cpu, "soco") elseif r < dt * 2.4 then agir(cpu, "chute")
					elseif golpes[eu.acao] and r < dt * 8 then cpu.acao, cpu.t = "defesa", 0 end
				end
			end
			golpear(eu, cpu) golpear(cpu, eu)
			eu.x, cpu.x = math.clamp(eu.x, -20, 20), math.clamp(cpu.x, -20, 20)
			if math.abs(eu.x - cpu.x) < 2.4 then
				local meio, lado = (eu.x + cpu.x) / 2, eu.x < cpu.x and 1.2 or -1.2
				eu.x, cpu.x = meio - lado, meio + lado
			end
			if eu.vida <= 0 or cpu.vida <= 0 then
				local v, p = eu.vida > 0 and eu or cpu, eu.vida > 0 and cpu or eu
				p.acao, p.t, v.acao = "ko", 0, "parado"
				v.vitorias += 1
				aviso.Text = (v == eu and "VOCÊ" or "CPU") .. (v.vitorias == 2 and " VENCEU A LUTA!" or " VENCEU O ROUND")
				pausa = 3
			end
		end
		desenhar(eu, cpu) desenhar(cpu, eu)
		tE.Text = "VOCÊ " .. math.ceil(eu.vida) .. " | Energia " .. eu.energia .. " | " .. eu.vitorias
		tC.Text = "CPU " .. math.ceil(cpu.vida) .. " | " .. cpu.vitorias
		local meio = (eu.x + cpu.x) / 2
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(Vector3.new(meio, Y + 6, 17 + math.abs(eu.x - cpu.x) * 0.5), Vector3.new(meio, Y + 3, 0))
	end)
end

-- ===== Jogo 2: Sobrevivência (coletar, forjar, construir, lutar) =====
local function sobreviver()
	local lp = game:GetService("Players").LocalPlayer
	local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local folder, ui, fechar = abrirJogo("sobrevivencia")
	local base = root.Position - Vector3.new(0, 3, 0)
	local mat = { madeira = 0, pedra = 0 }
	local vida, dano, mortos, inimigos = 100, 10, 0, {}
	local hud = IAUI.painel(ui, UDim2.new(0.5, -170, 0, 50), 340, 32, Color3.fromRGB(35, 40, 55))
	local t = IAUI.texto(hud, "", 15)
	local function mostrar()
		t.Text = "Vida " .. vida .. " | Madeira " .. mat.madeira .. " | Pedra " .. mat.pedra .. " | Abates " .. mortos
	end
	local function parte(tam, cf, cor, material)
		return new("Part", { Anchored = true, Size = tam, CFrame = cf, Color = cor, Material = material }, folder)
	end
	for i = 1, 16 do
		local ang = i / 16 * math.pi * 2
		local p = base + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (18 + (i % 3) * 8)
		local tipo = i % 2 == 0 and "madeira" or "pedra"
		local alvo
		if tipo == "madeira" then
			alvo = parte(Vector3.new(2, 8, 2), CFrame.new(p + Vector3.new(0, 4, 0)), Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
			IA3D.elipsoide(folder, CFrame.new(p + Vector3.new(0, 10, 0)), Vector3.new(9, 8, 9), Color3.fromRGB(45, 130, 55), Enum.Material.Grass)
		else
			alvo = parte(Vector3.new(5, 4, 5), CFrame.new(p + Vector3.new(0, 2, 0)), Color3.fromRGB(125, 125, 130), Enum.Material.Slate)
		end
		local pp = new("ProximityPrompt", { ActionText = "Coletar " .. tipo, HoldDuration = 0.5, RequiresLineOfSight = false,
			MaxActivationDistance = 10 }, alvo)
		pp.Triggered:Connect(function() mat[tipo] += 3 mostrar() end)
	end
	local azul, cinza = Color3.fromRGB(35, 110, 240), Color3.fromRGB(70, 76, 90)
	IAUI.botao(ui, "Espada (8 mad, 6 ped)", UDim2.new(1, -150, 0, 100), 140, 44, azul, function()
		if dano == 10 and mat.madeira >= 8 and mat.pedra >= 6 then
			mat.madeira -= 8 mat.pedra -= 6 dano = 34 mostrar()
		end
	end)
	IAUI.botao(ui, "Parede (4 mad)", UDim2.new(1, -150, 0, 152), 140, 44, cinza, function()
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if r and mat.madeira >= 4 then
			mat.madeira -= 4
			parte(Vector3.new(8, 8, 1), r.CFrame * CFrame.new(0, 1, -6), Color3.fromRGB(156, 110, 64), Enum.Material.WoodPlanks)
			mostrar()
		end
	end)
	IAUI.botao(ui, "Atacar", UDim2.new(1, -150, 0, 204), 140, 48, Color3.fromRGB(215, 50, 55), function()
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not r then return end
		for i = #inimigos, 1, -1 do
			local e = inimigos[i]
			if (e.pos - r.Position).Magnitude < 9 then
				e.vida -= dano
				burst(folder, e.pos, Color3.fromRGB(255, 180, 60), 20)
				if e.vida <= 0 then e.modelo:Destroy() table.remove(inimigos, i) mortos += 1 end
			end
		end
		mostrar()
	end)
	IAUI.botao(ui, "Sair", UDim2.new(1, -150, 0, 260), 140, 34, cinza, fechar)
	mostrar()
	local spawn, golpe, relogio, conn = 8, 0, 0, nil
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() return end
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not r then return end
		relogio += dt spawn -= dt golpe -= dt
		if spawn <= 0 and #inimigos < 5 then
			spawn = 6
			local ang = math.random() * 6.28
			local m = new("Model", { Name = "Inimigo" }, folder)
			table.insert(inimigos, { modelo = m, boneco = IA3D.lutador(m, Color3.fromRGB(110, 40, 160)), vida = 40,
				pos = base + Vector3.new(math.cos(ang) * 40, 3, math.sin(ang) * 40) })
		end
		for _, e in ipairs(inimigos) do
			local d = Vector3.new(r.Position.X - e.pos.X, 0, r.Position.Z - e.pos.Z)
			local perto = d.Magnitude < 4
			if not perto then e.pos += d.Unit * 6 * dt end
			local s = math.sin(relogio * 8)
			e.boneco.pose(CFrame.lookAt(e.pos, e.pos + (d.Magnitude > 0.1 and d or Vector3.zAxis)),
				{ be = perto and 1.2 + s or 1.3, bd = perto and 1.2 - s or 1.3, pe = perto and 0 or s * 0.6, pd = perto and 0 or -s * 0.6 })
			if perto and golpe <= 0 then
				golpe = 1
				vida -= 8
				if vida <= 0 then vida, mortos, dano = 100, 0, 10 mat.madeira, mat.pedra = 0, 0 end
				mostrar()
			end
		end
	end)
end

local menuJogos
jogosBtn.MouseButton1Click:Connect(function()
	if menuJogos and menuJogos.Parent then menuJogos:Destroy() return end
	menuJogos = new("Frame", { Position = UDim2.fromOffset(40, 40), Size = UDim2.fromOffset(260, 110), BackgroundColor3 = C.panel,
		ZIndex = 10 }, main)
	corner(menuJogos)
	for i, j in ipairs({ { "Jogo de Luta", luta }, { "Sobrevivência", sobreviver } }) do
		local b = button(j[1], UDim2.fromOffset(240, 42), UDim2.fromOffset(10, 8 + (i - 1) * 52), C.blue, menuJogos)
		b.ZIndex = 11
		b.MouseButton1Click:Connect(function() menuJogos:Destroy() j[2]() end)
	end
end)

-- ===== IA =====
local function systemPrompt()
	local mem = #state.memory > 0 and ("\nMemória do usuário:\n- " .. table.concat(state.memory, "\n- ")) or ""
	return [[Você é um programador especialista em Luau dentro do jogo Roblox "Studio Lite" (script de cliente). Responda em português do Brasil, com explicação curta e UM bloco ```lua com o código COMPLETO, que roda na hora. Se for só conversa, sem código.
Antes de responder, planeje e revise: todo if/function/for tem seu end, não há else solto, nada é usado antes de declarado.
Código: até 350 linhas, use WaitForChild e verifique nil.
Sistemas: guarde tudo que criar em uma Folder ou ScreenGui com nome "IA_<projeto>". Ao alterar um projeto, destrua a versão anterior e recrie com as mudanças, mantendo o resto. Desconecte eventos e encerre loops quando o objeto for destruído.
Não use emojis em nenhum texto ou interface.
Nomeie todo objeto de nível mais alto começando com IA_. Se pedirem para tirar algo, destrua por completo.
Modelagem 3D obrigatória: nunca faça bloco simples ou figura plana. Use a biblioteca já disponível IA3D: IA3D.elipsoide(pai, cframe, tamanho, cor, material) e IA3D.tubo(pai, {pontos Vector3}, {raios}, cor, material). Faça corpo, pescoço, cauda e pernas com tubo de raio variável; cabeça, músculos e olhos com elipsoide; dentes, garras e espinhos com tubo afinando até 0.05. Inclua barriga de outra cor e detalhes. Máximo de 600 partes.
Modelagem: Model com PrimaryPart, proporções coerentes, várias partes (Ball, Cylinder, WedgePart), cores e materiais variados, detalhes, WeldConstraint ou posição via PivotTo. Objetos do cliente podem aparecer só para o jogador.
Animação: as peças da IA3D são Anchored; agrupe cabeça, pernas e cauda em Models separados e anime com PivotTo em torno da junta no Heartbeat (ease in/out, antecipação, idle, andar, atacar).
UI: tema coerente, Scale e UISizeConstraint para celular, UICorner, UIStroke, UIPadding, UIListLayout, fonte Gotham, hover e entrada com TweenService.
VFX: combine camadas de ParticleEmitter (texturas rbxasset://textures/particles/smoke_main.dds, fire_main.dds, sparkles_main.dds) com Size, Transparency e Color em sequências, RotSpeed, Drag e LightEmission; use Trail, Beam, PointLight, detritos físicos falsos (Anchored, movidos no Heartbeat) e tremor de câmera leve. Furacão é um funil: fino embaixo, largo em cima, cada altura gira em velocidade diferente e balança. Para celular, mantenha menos de 800 partículas vivas e 150 partes. Não invente IDs de asset.
Não use loadstring nem apague objetos que você não criou.
Use a pesquisa na web quando precisar de documentação do Roblox, referências de como algo se parece ou mecânicas de um jogo.
UI estilo Stud (quando pedirem): local tela = IAUI.tela("IA_nome"); IAUI.painel(tela, UDim2, largura, altura, cor); IAUI.texto(painel, texto, tamanho); IAUI.botao(tela, texto, UDim2, largura, altura, cor, funcao).
Personagens e jogos de luta: local m = Instance.new("Model", pasta); local b = IA3D.lutador(m, cor); b.pose(cframe, {be=0, bd=0, pe=0, pd=0, giro=0}) a cada Heartbeat (braços e pernas em radianos). Luta precisa de alcance, dano, combo, defesa, especial, barra de vida, rounds, IA adversária e partículas no impacto.
Para lembrar uma preferência, inclua <memoria>texto curto</memoria>.]] .. mem
end

local function callAI(userText, image)
	local messages = {}
	for _, m in ipairs(state.history) do table.insert(messages, { role = m.role, content = m.content }) end
	table.insert(messages, { role = "user", content = userText })

	local gemini = state.apiKey:sub(1, 6) ~= "sk-ant"
	local url, headers, body
	if gemini then
		local contents = {}
		for i, m in ipairs(messages) do
			local parts = { { text = m.content } }
			if image and i == #messages then
				table.insert(parts, { inlineData = { mimeType = image.mime, data = image.data } })
			end
			table.insert(contents, { role = m.role == "assistant" and "model" or "user", parts = parts })
		end
		url = GEMINI_URL .. GEMINI_MODEL .. ":generateContent"
		headers = { ["Content-Type"] = "application/json", ["x-goog-api-key"] = state.apiKey }
		body = { systemInstruction = { parts = { { text = systemPrompt() } } }, contents = contents,
			generationConfig = { maxOutputTokens = 16000 }, tools = { { google_search = "__OBJ__" } } }
	else
		if image then
			messages[#messages].content = {
				{ type = "image", source = { type = "base64", media_type = image.mime, data = image.data } },
				{ type = "text", text = userText },
			}
		end
		url = API_URL
		headers = { ["Content-Type"] = "application/json", ["x-api-key"] = state.apiKey,
			["anthropic-version"] = "2023-06-01" }
		body = { model = MODEL, max_tokens = 16000, system = systemPrompt(), messages = messages,
			tools = { { type = "web_search_20250305", name = "web_search", max_uses = 4 } } }
	end

	local function enviar()
		local json = HttpService:JSONEncode(body):gsub('"__OBJ__"', "{}")
		return pcall(req, { Url = url, Method = "POST", Headers = headers, Body = json })
	end
	local ok, res = enviar()
	if ok and res.StatusCode >= 400 then -- chave sem pesquisa: tenta sem ela
		body.tools = nil
		ok, res = enviar()
	end
	if not ok then return nil, tostring(res) end
	local okd, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if not okd then return nil, "Erro HTTP " .. tostring(res.StatusCode) end

	local parts = data.content
	if gemini then
		local c = data.candidates and data.candidates[1]
		parts = c and c.content and c.content.parts
	end
	if not parts then
		return nil, (data.error and data.error.message) or ("Erro HTTP " .. tostring(res.StatusCode))
	end
	local out = ""
	for _, p in ipairs(parts) do
		if p.text then out ..= p.text end
	end
	if out == "" then return nil, "A IA não respondeu. Tente de novo." end

	table.insert(state.history, { role = "user", content = userText .. (image and " [foto]" or "") })
	table.insert(state.history, { role = "assistant", content = out })
	while #state.history > MAX_HISTORY do table.remove(state.history, 1) end
	save()
	return out
end

local lastError
local logConn = LogService.MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageError then lastError = msg end
end)
gui.Destroying:Connect(function() logConn:Disconnect() end)

local function visible(reply)
	return (reply:gsub("```lua.*```", "[código]"):gsub("```lua.*", "[código cortado]")
		:gsub("<memoria>.-</memoria>", ""))
end

local busy = false
local function ask(text, image)
	busy = true
	send.Text = "..."
	for attempt = 0, MAX_FIXES do
		local thinking = addMessage("Pensando...", C.ai)
		local reply, err = callAI(text, image)
		thinking.Parent:Destroy()
		if not reply then addMessage("Erro: " .. tostring(err), C.err) break end

		for m in reply:gmatch("<memoria>(.-)</memoria>") do table.insert(state.memory, m) end
		save()
		addMessage(visible(reply), C.ai)

		local code = reply:match("```luau?%s*\n(.-)```")
		local problem
		if code then
			local fn, cerr = loadstring("local IA3D = (getgenv and getgenv() or _G).IA3D; local IAUI = (getgenv and getgenv() or _G).IAUI; " .. code)
			if not fn then
				problem = tostring(cerr)
			else
				local before = snapshot()
				local ok, rerr = pcall(fn)
				track(before)
				if not ok then problem = tostring(rerr) end
			end
		elseif reply:find("```lua") then
			problem = "o código veio cortado, faça uma versão menor"
		end

		if not problem then
			if code then lastError = nil addMessage("Pronto.", C.blue) end
			break
		end
		lastError = problem
		addMessage("Erro: " .. problem .. (attempt < MAX_FIXES and "\nCorrigindo sozinho..." or "\nToque em Corrigir para tentar de novo."), C.err)
		text = "Seu último código falhou: " .. problem .. "\nCorrija e mande o código COMPLETO."
		image = nil
	end
	send.Text = "Enviar"
	busy = false
end

local function hasKey()
	if state.apiKey == "" then addMessage("Cole sua chave API e clique em Salvar.", C.err) return false end
	return true
end

send.MouseButton1Click:Connect(function()
	local text = input.Text
	if busy or (text:match("^%s*$") and not photo) then return end
	if text == "/limpar" then input.Text = "" state.history = {} save() addMessage("Conversa apagada.", C.panel) return end
	if text == "/esquecer" then input.Text = "" state.memory = {} save() addMessage("Memória apagada.", C.panel) return end
	if text == "/memoria" then
		input.Text = ""
		addMessage(#state.memory > 0 and table.concat(state.memory, "\n") or "Ainda não guardei nada.", C.panel)
		return
	end
	local cmd = text:lower():gsub("^%s+", ""):gsub("[%s%.!]+$", "")
	local wipe = { ["/tirar"] = true, ["tira tudo"] = true, ["tire tudo"] = true, ["apaga tudo"] = true,
		["apague tudo"] = true, ["remove tudo"] = true, ["remova tudo"] = true }
	if wipe[cmd] then
		input.Text = ""
		addMessage("Removido: " .. removeAll() .. " item(ns) criado(s).", C.panel)
		return
	end
	if text == "/furacao" then
		input.Text = ""
		local before = snapshot()
		local made = tornado()
		track(before)
		addMessage(made and "Furacão criado na sua frente. /furacao de novo remove." or "Furacão removido.", C.panel)
		return
	end
	if not hasKey() then return end
	if text:match("^%s*$") then text = "Veja a foto e corrija o problema que aparece." end
	input.Text = ""
	local image = photo
	photo = nil
	photoBtn.BackgroundColor3 = C.panel
	addMessage(text, C.blue, true)
	ask(text, image)
end)

fixBtn.MouseButton1Click:Connect(function()
	if busy or not hasKey() then return end
	if not lastError then addMessage("Nenhum erro registrado.", C.panel) return end
	ask("Corrija este erro e mande o código COMPLETO: " .. lastError)
end)

keyBtn.MouseButton1Click:Connect(function()
	local k = keyBox.Text:gsub("%s", "")
	if k ~= "" and not k:find("•") then
		state.apiKey = k
		save()
		keyBox.Text = "••••••••••"
		addMessage("Chave salva.", C.blue)
	end
end)

for _, m in ipairs(state.history) do
	local mine = m.role == "user"
	addMessage(visible(m.content), mine and C.blue or C.ai, mine)
end
if #state.history == 0 then
	addMessage("Oi! Cole sua chave API em cima e me peça qualquer coisa.", C.ai)
end

main.Size = UDim2.fromOffset(340, 0)
TweenService:Create(main, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(340, H) }):Play()
