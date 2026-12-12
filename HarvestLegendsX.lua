--[[
	HARVEST LEGENDS X  -  mini jogo de lenhador (mapa + arvores + botoes + animacoes)

	COMO USAR
	  * Delta (executor): cole tudo e execute. Roda como script de cliente:
	    cria o mapa, a HUD, o machado e a animacao de andar/cortar.
	  * Studio Lite: cole o MESMO codigo dentro de um "Script" (nao LocalScript)
	    em ServerScriptService. Ele cria o mapa de verdade no Workspace
	    (pasta HarvestLegendsX_Mapa) - ai voce edita e salva pelo Studio Lite.
	    Para jogar com HUD/cortar, cole tambem num "LocalScript" em StarterPlayerScripts.

	CONTROLES
	  * Botao CORTAR (ou toque no slot do machado / tecla E / clique): bate na arvore mais proxima
	  * AUTO: corta sozinho quando voce chega perto de uma arvore
	  * Pise na area VERDE (a esquerda do spawn) para vender a madeira
	  * Botoes da esquerda: Loja, Mochila, Missoes, Config
]]

----------------------------------------------------------------------
-- CONFIG (mexa aqui)
----------------------------------------------------------------------
local CONFIG = {
	NOME_MAPA        = "HarvestLegendsX_Mapa",
	TAMANHO_CHAO     = 520,    -- lado do chao em studs
	ESPACAMENTO      = 42,     -- distancia entre arvores (menor = mais arvores)
	NUM_FLORES       = 140,
	NUM_PEDRAS       = 45,
	RESPAWN_ARVORE   = 14,     -- segundos para a arvore voltar
	PRECO_MADEIRA    = 12,     -- moedas por madeira vendida
	ALCANCE_CORTE    = 11,     -- distancia maxima para acertar a arvore
	SALVAR_PROGRESSO = true,   -- usa writefile do executor (se existir)
}

----------------------------------------------------------------------
-- Servicos e helpers
----------------------------------------------------------------------
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local Lighting         = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local Debris           = game:GetService("Debris")
local HttpService      = game:GetService("HttpService")
local Workspace        = game:GetService("Workspace")

local EH_SERVIDOR = RunService:IsServer()

-- se o script ja foi executado antes (executor), limpa a versao antiga
if typeof(getgenv) == "function" then
	local g = getgenv()
	if g.HLX_LIMPAR then pcall(g.HLX_LIMPAR) end
end

local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local function mk(classe, props, parent)
	local o = Instance.new(classe)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function part(props, parent, classe)
	local p = Instance.new(classe or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end

local function deco(props, parent) -- peca decorativa (sem colisao, barata)
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return part(props, parent)
end

local rng = Random.new(2024)
local function rnd(a, b) return rng:NextNumber(a, b) end

local function etiqueta(parent, texto, tamanho, offset, cor, maxDist)
	local bb = mk("BillboardGui", {
		Name = "Etiqueta",
		Size = tamanho or UDim2.new(0, 260, 0, 56),
		StudsOffset = offset or Vector3.new(0, 0, 0),
		MaxDistance = maxDist or 150,
		LightInfluence = 0,
	}, parent)
	local tl = mk("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Text = texto, TextScaled = true, Font = Enum.Font.FredokaOne,
		TextColor3 = cor or C(255, 255, 255),
	}, bb)
	mk("UIStroke", { Thickness = 2, Color = C(20, 20, 20) }, tl)
	return bb
end

----------------------------------------------------------------------
-- ILUMINACAO
----------------------------------------------------------------------
local function configurarIluminacao()
	for _, n in ipairs({ "HLX_Atmosfera", "HLX_Bloom", "HLX_Cor", "HLX_Raios" }) do
		local v = Lighting:FindFirstChild(n)
		if v then v:Destroy() end
	end
	pcall(function()
		Lighting.ClockTime = 14.5
		Lighting.Brightness = 2.4
		Lighting.GlobalShadows = true
		Lighting.Ambient = C(105, 115, 130)
		Lighting.OutdoorAmbient = C(135, 145, 160)
	end)
	pcall(function()
		mk("Atmosphere", { Name = "HLX_Atmosfera", Density = 0.28, Offset = 0.25,
			Color = C(190, 206, 228), Decay = C(120, 135, 160), Glare = 0.2, Haze = 1.4 }, Lighting)
		mk("BloomEffect", { Name = "HLX_Bloom", Intensity = 0.3, Size = 24, Threshold = 1.1 }, Lighting)
		mk("ColorCorrectionEffect", { Name = "HLX_Cor", Saturation = 0.18, Contrast = 0.08,
			TintColor = C(255, 248, 240) }, Lighting)
		mk("SunRaysEffect", { Name = "HLX_Raios", Intensity = 0.08, Spread = 0.8 }, Lighting)
	end)
end

----------------------------------------------------------------------
-- MAPA
----------------------------------------------------------------------
local EXCLUSOES = {
	{ 0, 0, 40 },       -- praca do spawn
	{ 72, -62, 36 },    -- lagoa
	{ -60, 0, 24 },     -- zona de venda
	{ 60, 0, 24 },      -- loja
}

local function livre(x, z, margem)
	for _, e in ipairs(EXCLUSOES) do
		local dx, dz = x - e[1], z - e[2]
		if math.sqrt(dx * dx + dz * dz) < e[3] + margem then return false end
	end
	if math.abs(z) < 7 + margem and math.abs(x) < 80 then return false end -- caminho
	return true
end

local TIPOS = {
	normal  = { escala = 1.0,  hp = 6,  madeira = 1, moeda = 2,  xp = 6,
		copa = { C(80, 165, 64), C(98, 184, 74), C(66, 146, 56) }, tronco = C(139, 92, 50) },
	grande  = { escala = 1.5,  hp = 12, madeira = 3, moeda = 4,  xp = 16,
		copa = { C(72, 158, 60), C(90, 176, 70), C(60, 138, 52) }, tronco = C(128, 84, 46) },
	dourada = { escala = 1.25, hp = 18, madeira = 6, moeda = 10, xp = 45,
		copa = { C(255, 208, 60), C(255, 226, 110), C(238, 184, 40) }, tronco = C(190, 140, 40) },
}

local function criarArvore(pasta, base, tipoNome, idx)
	local T = TIPOS[tipoNome]
	local s = T.escala
	local altura = 14 * s
	local m = mk("Model", { Name = "Arvore_" .. idx }, nil)

	local tronco = part({
		Name = "Tronco", Size = Vector3.new(3 * s, altura, 3 * s),
		Position = base + Vector3.new(0, altura / 2, 0),
		Color = T.tronco, Material = Enum.Material.Wood,
	}, m)

	local function copa(nome, tam, off, cor)
		return part({
			Name = nome, Size = tam * s,
			Position = base + Vector3.new(0, altura, 0) + off * s,
			Color = cor, Material = Enum.Material.Grass, CanCollide = false,
		}, m)
	end
	local g = T.copa
	local c1 = copa("Copa1", Vector3.new(11, 8, 11), Vector3.new(0, 2.5, 0), g[1])
	copa("Copa2", Vector3.new(7, 6, 7), Vector3.new(0, 7.5, 0), g[2])
	copa("Copa3", Vector3.new(6, 5, 6), Vector3.new(5.5, 0.5, 3), g[3])
	copa("Copa4", Vector3.new(6, 5, 6), Vector3.new(-4.5, 1, -4), g[2])
	copa("Copa5", Vector3.new(5, 4, 5), Vector3.new(-3, 0, 5.5), g[3])

	if tipoNome == "dourada" then
		etiqueta(c1, "⭐", UDim2.new(0, 60, 0, 60), Vector3.new(0, 7 * s, 0), C(255, 230, 90), 120)
	end

	m:SetAttribute("Tipo", tipoNome)
	m:SetAttribute("HP", T.hp)
	m:SetAttribute("Madeira", T.madeira)
	m:SetAttribute("Moeda", T.moeda)
	m:SetAttribute("XP", T.xp)
	m:SetAttribute("AlturaTronco", altura)
	m:SetAttribute("Base", base)
	m.PrimaryPart = tronco
	m.Parent = pasta
	return m
end

local function cerca(parent, a, b)
	local dir = b - a
	local len = dir.Magnitude
	local n = math.max(1, math.floor(len / 4))
	for i = 0, n do
		local p = a + dir * (i / n)
		part({ Name = "Poste", Size = Vector3.new(0.7, 3.2, 0.7), Position = p + Vector3.new(0, 1.6, 0),
			Color = C(140, 95, 55), Material = Enum.Material.Wood }, parent)
	end
	local meio = (a + b) / 2
	for _, h in ipairs({ 1.2, 2.5 }) do
		local up = Vector3.new(0, h, 0)
		part({ Name = "Travessa", Size = Vector3.new(0.35, 0.35, len),
			CFrame = CFrame.lookAt(meio + up, b + up),
			Color = C(160, 112, 64), Material = Enum.Material.Wood }, parent)
	end
end

local function lampada(parent, pos)
	part({ Name = "Poste", Size = Vector3.new(0.6, 9, 0.6), Position = pos + Vector3.new(0, 4.5, 0),
		Color = C(45, 48, 56), Material = Enum.Material.Metal }, parent)
	local luz = part({ Name = "Lampada", Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8),
		Position = pos + Vector3.new(0, 9.4, 0), Color = C(255, 225, 140), Material = Enum.Material.Neon,
		CanCollide = false }, parent)
	mk("PointLight", { Range = 22, Brightness = 0.9, Color = C(255, 220, 150) }, luz)
end

local function banco(parent, pos, yaw)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	local function p(nome, tam, off, cor)
		part({ Name = nome, Size = tam, CFrame = cf * CFrame.new(off), Color = cor, Material = Enum.Material.Wood }, parent)
	end
	p("Assento", Vector3.new(5, 0.4, 1.8), Vector3.new(0, 1.7, 0), C(150, 100, 58))
	p("Encosto", Vector3.new(5, 1.4, 0.35), Vector3.new(0, 2.7, 0.8), C(140, 92, 52))
	p("PernaE", Vector3.new(0.4, 1.7, 1.6), Vector3.new(-2.2, 0.85, 0), C(60, 60, 66))
	p("PernaD", Vector3.new(0.4, 1.7, 1.6), Vector3.new(2.2, 0.85, 0), C(60, 60, 66))
end

local function construirLoja(parent, cx)
	local madeira = C(150, 108, 66)
	part({ Name = "Piso", Size = Vector3.new(24, 0.5, 24), Position = Vector3.new(cx, 0.25, 0),
		Color = madeira, Material = Enum.Material.WoodPlanks }, parent)
	part({ Name = "ParedeFundo", Size = Vector3.new(1, 10, 22), Position = Vector3.new(cx + 11.5, 5.5, 0),
		Color = C(170, 125, 80), Material = Enum.Material.WoodPlanks }, parent)
	part({ Name = "ParedeLado1", Size = Vector3.new(22, 10, 1), Position = Vector3.new(cx, 5.5, 11.5),
		Color = C(170, 125, 80), Material = Enum.Material.WoodPlanks }, parent)
	part({ Name = "ParedeLado2", Size = Vector3.new(22, 10, 1), Position = Vector3.new(cx, 5.5, -11.5),
		Color = C(170, 125, 80), Material = Enum.Material.WoodPlanks }, parent)
	part({ Name = "Telhado", Size = Vector3.new(28, 1.2, 27), Position = Vector3.new(cx, 11.1, 0),
		Color = C(170, 60, 55), Material = Enum.Material.Brick }, parent)
	-- balcao com o prompt de abrir a loja
	local balcao = part({ Name = "Balcao", Size = Vector3.new(3, 3.2, 14), Position = Vector3.new(cx - 3, 2.1, 0),
		Color = C(120, 78, 44), Material = Enum.Material.Wood }, parent)
	mk("ProximityPrompt", { Name = "PromptLoja", ActionText = "Abrir loja", ObjectText = "Loja de Machados",
		HoldDuration = 0, MaxActivationDistance = 14, RequiresLineOfSight = false }, balcao)
	-- machados na parede
	for i = -1, 1 do
		part({ Name = "Cabo", Size = Vector3.new(0.4, 3, 0.4), CFrame = CFrame.new(cx + 10.7, 6, i * 5) * CFrame.Angles(0, 0, math.rad(25)),
			Color = C(110, 72, 40), Material = Enum.Material.Wood, CanCollide = false }, parent)
		part({ Name = "Lamina", Size = Vector3.new(0.3, 1.2, 1.4), CFrame = CFrame.new(cx + 10.5, 7.3, i * 5 + 0.2),
			Color = C(200, 205, 215), Material = Enum.Material.Metal, CanCollide = false }, parent)
	end
	-- caixotes
	part({ Name = "Caixa", Size = Vector3.new(3, 3, 3), Position = Vector3.new(cx + 8, 2, 7.5),
		Color = C(168, 122, 70), Material = Enum.Material.WoodPlanks }, parent)
	part({ Name = "Caixa", Size = Vector3.new(2.4, 2.4, 2.4), Position = Vector3.new(cx + 8.3, 4.7, 7.8),
		Color = C(150, 106, 60), Material = Enum.Material.WoodPlanks }, parent)
	local placa = part({ Name = "Placa", Size = Vector3.new(1, 3.4, 18), Position = Vector3.new(cx - 13.4, 13.4, 0),
		Color = C(96, 62, 34), Material = Enum.Material.Wood }, parent)
	etiqueta(placa, "🛒 LOJA DE MACHADOS", UDim2.new(0, 340, 0, 64), Vector3.new(-1, 0, 0), C(255, 226, 120), 200)
	for _, z in ipairs({ -12, 12 }) do lampada(parent, Vector3.new(cx - 15, 0, z)) end
	cerca(parent, Vector3.new(cx - 15, 0, -14), Vector3.new(cx - 15, 0, -10))
end

local function construirZonaVenda(parent, cx)
	local pad = part({ Name = "ZonaVenda", Size = Vector3.new(24, 0.5, 24), Position = Vector3.new(cx, 0.25, 0),
		Color = C(70, 200, 95), Material = Enum.Material.SmoothPlastic }, parent)
	-- borda mais escura
	local bordas = {
		{ Vector3.new(24, 0.6, 1), Vector3.new(cx, 0.3, 11.5) },
		{ Vector3.new(24, 0.6, 1), Vector3.new(cx, 0.3, -11.5) },
		{ Vector3.new(1, 0.6, 22), Vector3.new(cx + 11.5, 0.3, 0) },
		{ Vector3.new(1, 0.6, 22), Vector3.new(cx - 11.5, 0.3, 0) },
	}
	for _, b in ipairs(bordas) do
		part({ Name = "Borda", Size = b[1], Position = b[2], Color = C(40, 150, 70) }, parent)
	end
	-- barraca de madeira ao fundo
	for _, z in ipairs({ -9, 9 }) do
		part({ Name = "Pilar", Size = Vector3.new(1, 9, 1), Position = Vector3.new(cx - 9, 5, z),
			Color = C(130, 88, 50), Material = Enum.Material.Wood }, parent)
	end
	part({ Name = "Toldo", Size = Vector3.new(6, 0.8, 22), Position = Vector3.new(cx - 9, 9.8, 0),
		Color = C(235, 235, 235), Material = Enum.Material.Fabric }, parent)
	for i = -4, 4, 2 do
		part({ Name = "ListraToldo", Size = Vector3.new(6.02, 0.82, 2.2), Position = Vector3.new(cx - 9, 9.8, i * 2.4),
			Color = C(220, 60, 60), Material = Enum.Material.Fabric }, parent)
	end
	part({ Name = "Balcao", Size = Vector3.new(2.6, 3, 14), Position = Vector3.new(cx - 9, 2, 0),
		Color = C(120, 78, 44), Material = Enum.Material.Wood }, parent)
	-- pilha de toras decorativa
	for i = 0, 2 do
		part({ Name = "Tora", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 1.6, 1.6),
			CFrame = CFrame.new(cx + 6, 1.1 + (i == 2 and 1.3 or 0), -7 + (i % 2) * 1.7 - (i == 2 and 0.85 or 0)),
			Color = C(150, 100, 58), Material = Enum.Material.Wood }, parent)
	end
	etiqueta(pad, "💰 VENDER MADEIRA\nfique em cima da area verde", UDim2.new(0, 360, 0, 90), Vector3.new(0, 9, 0), C(120, 255, 150), 220)
	lampada(parent, Vector3.new(cx + 14, 0, 14))
	lampada(parent, Vector3.new(cx + 14, 0, -14))
	return pad
end

local function buildMap()
	local velho = Workspace:FindFirstChild(CONFIG.NOME_MAPA)
	if velho then velho:Destroy() end

	local map = mk("Folder", { Name = CONFIG.NOME_MAPA }, Workspace)
	map:SetAttribute("CriadoPor", EH_SERVIDOR and "servidor" or "cliente")
	local fTerreno = mk("Folder", { Name = "Terreno" }, map)
	local fArvores = mk("Folder", { Name = "Arvores" }, map)
	local fDeco    = mk("Folder", { Name = "Decoracao" }, map)
	local fLojas   = mk("Folder", { Name = "Lojas" }, map)

	local S = CONFIG.TAMANHO_CHAO

	-- chao de grama
	-- (topo em y=0.2 para nao brigar com o baseplate do jogo em y=0)
	part({ Name = "Grama", Size = Vector3.new(S, 2, S), Position = Vector3.new(0, -0.8, 0),
		Color = C(96, 164, 72), Material = Enum.Material.Grass }, fTerreno)

	-- paredes invisiveis nas bordas
	local h = S / 2
	for _, w in ipairs({
		{ Vector3.new(S, 120, 2), Vector3.new(0, 55, h) },
		{ Vector3.new(S, 120, 2), Vector3.new(0, 55, -h) },
		{ Vector3.new(2, 120, S), Vector3.new(h, 55, 0) },
		{ Vector3.new(2, 120, S), Vector3.new(-h, 55, 0) },
	}) do
		part({ Name = "ParedeInvisivel", Size = w[1], Position = w[2], Transparency = 1, CanQuery = false }, fTerreno)
	end

	-- caminho de terra + praca
	part({ Name = "Caminho", Size = Vector3.new(140, 0.2, 7), Position = Vector3.new(0, 0.28, 0),
		Color = C(150, 118, 78), Material = Enum.Material.Ground }, fTerreno)
	part({ Name = "Praca", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 48, 48),
		CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(150, 150, 158), Material = Enum.Material.Cobblestone }, fTerreno)
	part({ Name = "PracaCentro", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 26, 26),
		CFrame = CFrame.new(0, 0.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(190, 190, 198), Material = Enum.Material.Concrete }, fTerreno)

	-- spawn
	local sp = Instance.new("SpawnLocation")
	sp.Name = "Spawn"
	sp.Size = Vector3.new(8, 1, 8)
	sp.Position = Vector3.new(0, 0.75, 0)
	sp.Anchored = true
	sp.Neutral = true
	sp.Duration = 0
	sp.Color = C(255, 214, 120)
	sp.Material = Enum.Material.SmoothPlastic
	sp.TopSurface = Enum.SurfaceType.Smooth
	sp.Parent = fTerreno
	etiqueta(sp, "🌲 HARVEST LEGENDS X 🌲", UDim2.new(0, 420, 0, 70), Vector3.new(0, 14, 0), C(255, 235, 140), 260)

	-- lagoa
	part({ Name = "AreiaLagoa", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 62, 62),
		CFrame = CFrame.new(72, 0.15, -62) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(222, 205, 150), Material = Enum.Material.Sand }, fTerreno)
	part({ Name = "Agua", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 52, 52),
		CFrame = CFrame.new(72, 0.2, -62) * CFrame.Angles(0, 0, math.rad(90)),
		Color = C(60, 150, 220), Material = Enum.Material.Glass, Transparency = 0.3, Reflectance = 0.15,
		CanCollide = false }, fTerreno)
	for i = 1, 6 do
		local a, r = rnd(0, math.pi * 2), rnd(4, 20)
		deco({ Name = "Vitoria", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 3, 3),
			CFrame = CFrame.new(72 + math.cos(a) * r, 0.45, -62 + math.sin(a) * r) * CFrame.Angles(0, 0, math.rad(90)),
			Color = C(70, 170, 80) }, fDeco)
	end
	banco(fDeco, Vector3.new(72, 0, -22), 180)
	banco(fDeco, Vector3.new(30, 0, -62), 90)
	banco(fDeco, Vector3.new(0, 0, 18), 0)
	banco(fDeco, Vector3.new(0, 0, -18), 180)

	-- lojas
	construirZonaVenda(fLojas, -60)
	construirLoja(fLojas, 60)

	-- lampadas
	for _, p in ipairs({ { 16, 16 }, { -16, 16 }, { 16, -16 }, { -16, -16 }, { 40, 5 }, { -40, 5 }, { 40, -5 }, { -40, -5 } }) do
		lampada(fDeco, Vector3.new(p[1], 0, p[2]))
	end

	-- pedras
	local n = 0
	local tentativas = 0
	while n < CONFIG.NUM_PEDRAS and tentativas < 400 do
		tentativas += 1
		local x, z = rnd(-220, 220), rnd(-220, 220)
		if livre(x, z, 4) then
			n += 1
			local sz = rnd(2, 6)
			part({ Name = "Pedra", Size = Vector3.new(sz, sz * rnd(0.6, 1), sz * rnd(0.8, 1.3)),
				CFrame = CFrame.new(x, sz * 0.3, z) * CFrame.Angles(rnd(-0.2, 0.2), rnd(0, 6.28), rnd(-0.2, 0.2)),
				Color = C(110 + rng:NextInteger(0, 40), 112 + rng:NextInteger(0, 36), 118 + rng:NextInteger(0, 30)),
				Material = Enum.Material.Slate }, fDeco)
		end
	end

	-- flores
	local cores = { C(255, 90, 120), C(255, 210, 70), C(255, 255, 255), C(170, 110, 255), C(255, 150, 60), C(90, 190, 255) }
	n, tentativas = 0, 0
	while n < CONFIG.NUM_FLORES and tentativas < 800 do
		tentativas += 1
		local x, z = rnd(-210, 210), rnd(-210, 210)
		if livre(x, z, 2) then
			n += 1
			deco({ Name = "Haste", Size = Vector3.new(0.15, 1.2, 0.15), Position = Vector3.new(x, 0.6, z), Color = C(60, 140, 60) }, fDeco)
			deco({ Name = "Flor", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8),
				Position = Vector3.new(x, 1.3, z), Color = cores[rng:NextInteger(1, #cores)] }, fDeco)
		end
	end

	-- montanhas ao redor
	for i = 1, 30 do
		local a = (i / 30) * math.pi * 2 + rnd(-0.05, 0.05)
		local r = S / 2 - rnd(5, 22)
		local sx, sy, sz = rnd(50, 90), rnd(40, 95), rnd(50, 90)
		local pos = Vector3.new(math.cos(a) * r, sy / 2 - 6, math.sin(a) * r)
		local yaw = rnd(0, 6.28)
		part({ Name = "Montanha", Size = Vector3.new(sx, sy, sz), CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0),
			Color = C(105 + rng:NextInteger(0, 18), 112 + rng:NextInteger(0, 18), 120 + rng:NextInteger(0, 18)),
			Material = Enum.Material.Slate, CanQuery = false }, fDeco)
		if sy > 60 then
			part({ Name = "Neve", Size = Vector3.new(sx * 0.62, sy * 0.22, sz * 0.62),
				CFrame = CFrame.new(pos + Vector3.new(0, sy / 2 - sy * 0.11 + 0.4, 0)) * CFrame.Angles(0, yaw, 0),
				Color = C(245, 248, 255), Material = Enum.Material.Snow, CanQuery = false }, fDeco)
		end
	end

	-- nuvens
	for i = 1, 14 do
		local base = Vector3.new(rnd(-320, 320), rnd(115, 160), rnd(-320, 320))
		for j = 1, 4 do
			deco({ Name = "Nuvem", Size = Vector3.new(rnd(28, 50), rnd(8, 12), rnd(18, 30)),
				Position = base + Vector3.new(rnd(-18, 18), rnd(-3, 3), rnd(-10, 10)),
				Color = C(255, 255, 255), Transparency = 0.12 }, fDeco)
		end
	end

	-- cerquinhas perto da loja e da area de venda
	cerca(fDeco, Vector3.new(-80, 0, -14), Vector3.new(-80, 0, -34))
	cerca(fDeco, Vector3.new(80, 0, 14), Vector3.new(80, 0, 34))

	-- arvores: anel perto do spawn (como no video) + floresta espalhada
	local idx = 0
	for i = 1, 6 do
		local a = (i / 6) * math.pi * 2 + 0.4
		idx += 1
		criarArvore(fArvores, Vector3.new(math.cos(a) * 33, 0, math.sin(a) * 33), "normal", idx)
	end
	local E = CONFIG.ESPACAMENTO
	local N = math.floor(210 / E)
	for gx = -N, N do
		for gz = -N, N do
			local x = gx * E + rnd(-E * 0.25, E * 0.25)
			local z = gz * E + rnd(-E * 0.25, E * 0.25)
			if livre(x, z, 8) and math.sqrt(x * x + z * z) < 215 then
				local r = rng:NextNumber()
				local tipo = (r < 0.68 and "normal") or (r < 0.95 and "grande") or "dourada"
				idx += 1
				criarArvore(fArvores, Vector3.new(x, 0, z), tipo, idx)
			end
		end
	end

	return map
end

----------------------------------------------------------------------
-- Cria o mapa
--   Servidor (Script no Studio Lite)  -> mapa real, editavel e salvavel
--   Cliente  (Delta / LocalScript)    -> reaproveita o mapa do servidor se existir
----------------------------------------------------------------------
configurarIluminacao()

local map = Workspace:FindFirstChild(CONFIG.NOME_MAPA)
if EH_SERVIDOR then
	map = buildMap()
	print("[HarvestLegendsX] Mapa criado em Workspace." .. CONFIG.NOME_MAPA .. " - edite pelo Explorer.")
	return
end
if map and map:GetAttribute("CriadoPor") == "cliente" then
	map:Destroy()
	map = nil
end
if not map then map = buildMap() end

----------------------------------------------------------------------
-- A PARTIR DAQUI: JOGO (so cliente)
----------------------------------------------------------------------
local player = Players.LocalPlayer
local conexoes = {}
local function ligar(sinal, fn)
	local c = sinal:Connect(fn)
	table.insert(conexoes, c)
	return c
end
local parado = false

local MACHADOS = {
	{ nome = "Machado de Madeira",  dano = 1, preco = 0,    cor = C(170, 120, 70) },
	{ nome = "Machado de Pedra",    dano = 2, preco = 150,  cor = C(150, 152, 160) },
	{ nome = "Machado de Ferro",    dano = 3, preco = 600,  cor = C(215, 220, 232) },
	{ nome = "Machado de Ouro",     dano = 5, preco = 2200, cor = C(255, 205, 50) },
	{ nome = "Machado de Diamante", dano = 8, preco = 8000, cor = C(90, 225, 255) },
}

local MISSOES = {
	{ id = "m1", texto = "Derrube 10 árvores",   campo = "arvores",  alvo = 10,  premio = 100 },
	{ id = "m2", texto = "Derrube 50 árvores",   campo = "arvores",  alvo = 50,  premio = 600 },
	{ id = "m3", texto = "Venda 100 madeiras",   campo = "vendidas", alvo = 100, premio = 1000 },
}

local HORAS = {
	{ "Dia ☀️",   14.5, 2.4 },
	{ "Tarde 🌇", 17.9, 2.0 },
	{ "Noite 🌙", 23.0, 1.0 },
}
local VELOCIDADES = { 16, 24, 32 }

local function dadosPadrao()
	return { nivel = 1, xp = 0, moedas = 0, madeira = 0, machado = 1,
		arvores = 0, vendidas = 0, auto = false, vel = 1, hora = 1, missoesOk = {} }
end
local dados = dadosPadrao()

-- salvar / carregar (somente executores que tem writefile)
local ARQUIVO = "HarvestLegendsX_save.json"
local function salvar()
	if not CONFIG.SALVAR_PROGRESSO or typeof(writefile) ~= "function" then return end
	pcall(function() writefile(ARQUIVO, HttpService:JSONEncode(dados)) end)
end
local function carregar()
	if not CONFIG.SALVAR_PROGRESSO or typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then return end
	pcall(function()
		if isfile(ARQUIVO) then
			local t = HttpService:JSONDecode(readfile(ARQUIVO))
			if type(t) == "table" then
				for k, v in pairs(t) do
					if dados[k] ~= nil then dados[k] = v end
				end
			end
		end
	end)
end
carregar()

local function xpNecessario(n) return 30 + (n - 1) * 25 end
local function tituloDoNivel(n)
	if n < 5 then return "Novato" elseif n < 10 then return "Lenhador" elseif n < 20 then return "Mestre" end
	return "Lenda"
end
local function fmt(n)
	local s = tostring(math.floor(n))
	local r = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if r:sub(1, 1) == "." then r = r:sub(2) end
	return r
end

local fx = mk("Folder", { Name = "HLX_FX" }, Workspace)

-- declaracoes antecipadas
local abrirPainel, atualizarHUD, aviso, popupMundo, atualizarMachadoVisual, iniciarGolpe, equipar
local rig = nil
local equipado = true

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local function arredondar(o, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function contorno(o, cor, esp)
	return mk("UIStroke", { Color = cor or C(0, 0, 0), Thickness = esp or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function contornoTexto(o, esp) return mk("UIStroke", { Color = C(15, 15, 20), Thickness = esp or 2 }, o) end

local gui = mk("ScreenGui", { Name = "HLX_UI", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
gui.Parent = player:WaitForChild("PlayerGui")

-- botoes da esquerda
local painelAtual = nil
local painel
local function alternarPainel(nome)
	if painel.Visible and painelAtual == nome then
		painel.Visible = false
		painelAtual = nil
	else
		abrirPainel(nome)
	end
end

local colunaEsq = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0.5, -104),
	Size = UDim2.new(0, 46, 0, 208) }, gui)
mk("UIListLayout", { Padding = UDim.new(0, 8) }, colunaEsq)
for i, b in ipairs({
	{ "🛒", "loja", C(70, 140, 255) },
	{ "🎒", "mochila", C(235, 130, 50) },
	{ "📜", "missoes", C(240, 190, 60) },
	{ "⚙️", "config", C(110, 120, 140) },
}) do
	local btn = mk("TextButton", { Size = UDim2.new(0, 46, 0, 46), BackgroundColor3 = b[3],
		Text = b[1], TextSize = 24, Font = Enum.Font.SourceSansBold, LayoutOrder = i }, colunaEsq)
	arredondar(btn, 12)
	contorno(btn, C(255, 255, 255), 2)
	ligar(btn.Activated, function() alternarPainel(b[2]) end)
end

-- bloco de status (nivel, xp, moedas, madeira)
local bloco = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 12, 1, -176),
	Size = UDim2.new(0, 220, 0, 112) }, gui)
local lblNivel = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
	Text = "Lv 1   0/30", TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.FredokaOne,
	TextSize = 16, TextColor3 = C(255, 255, 255) }, bloco)
contornoTexto(lblNivel)
local barraFundo = mk("Frame", { Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(0, 190, 0, 10),
	BackgroundColor3 = C(20, 22, 32), BorderSizePixel = 0 }, bloco)
arredondar(barraFundo, 5)
contorno(barraFundo, C(0, 0, 0), 1)
local barraXP = mk("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C(90, 215, 130), BorderSizePixel = 0 }, barraFundo)
arredondar(barraXP, 5)

local pilulaMoeda = mk("Frame", { Position = UDim2.new(0, 0, 0, 42), Size = UDim2.new(0, 150, 0, 34),
	BackgroundColor3 = C(22, 26, 38), BackgroundTransparency = 0.2 }, bloco)
arredondar(pilulaMoeda, 17)
local moedaIcone = mk("TextLabel", { Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(0, 28, 0, 28),
	BackgroundColor3 = C(255, 196, 40), Text = "$", Font = Enum.Font.FredokaOne, TextSize = 18,
	TextColor3 = C(150, 90, 0) }, pilulaMoeda)
arredondar(moedaIcone, 14)
contorno(moedaIcone, C(200, 130, 10), 2)
local lblMoedas = mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 38, 0, 0),
	Size = UDim2.new(1, -44, 1, 0), Text = "$0", TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = C(255, 226, 90) }, pilulaMoeda)
contornoTexto(lblMoedas)

local pilulaMadeira = mk("Frame", { Position = UDim2.new(0, 0, 0, 80), Size = UDim2.new(0, 110, 0, 28),
	BackgroundColor3 = C(22, 26, 38), BackgroundTransparency = 0.2 }, bloco)
arredondar(pilulaMadeira, 14)
local lblMadeira = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
	Text = "🪵 0", Font = Enum.Font.FredokaOne, TextSize = 17, TextColor3 = C(235, 200, 150) }, pilulaMadeira)

-- hotbar (slot do machado)
local slot = mk("TextButton", { Name = "Slot1", Position = UDim2.new(0.5, -31, 1, -86), Size = UDim2.new(0, 62, 0, 62),
	BackgroundColor3 = C(35, 40, 56), BackgroundTransparency = 0.1, Text = "🪓", TextSize = 34,
	Font = Enum.Font.SourceSansBold }, gui)
arredondar(slot, 12)
local slotBorda = contorno(slot, C(90, 170, 255), 3)
mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0, 2), Size = UDim2.new(0, 14, 0, 14),
	Text = "1", Font = Enum.Font.FredokaOne, TextSize = 12, TextColor3 = C(255, 255, 255) }, slot)
local lblMachado = mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0.5, -110, 1, -106),
	Size = UDim2.new(0, 220, 0, 18), Text = "", Font = Enum.Font.FredokaOne, TextSize = 14,
	TextColor3 = C(255, 255, 255) }, gui)
contornoTexto(lblMachado, 1.5)

-- botoes de acao (direita)
local btnCortar = mk("TextButton", { Position = UDim2.new(1, -108, 1, -262), Size = UDim2.new(0, 86, 0, 86),
	BackgroundColor3 = C(232, 92, 52), Text = "🪓\nCORTAR", TextSize = 15, Font = Enum.Font.FredokaOne,
	TextColor3 = C(255, 255, 255) }, gui)
arredondar(btnCortar, 43)
contorno(btnCortar, C(255, 255, 255), 3)

local btnAuto = mk("TextButton", { Position = UDim2.new(1, -196, 1, -238), Size = UDim2.new(0, 74, 0, 38),
	BackgroundColor3 = C(70, 78, 98), Text = "AUTO", TextSize = 15, Font = Enum.Font.FredokaOne,
	TextColor3 = C(255, 255, 255) }, gui)
arredondar(btnAuto, 19)
contorno(btnAuto, C(255, 255, 255), 2)

-- avisos no topo
local avisos = mk("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 70), Size = UDim2.new(0, 340, 0, 200) }, gui)
mk("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder }, avisos)
local ordemAviso = 0
aviso = function(texto, cor)
	ordemAviso += 1
	local l = mk("TextLabel", { Size = UDim2.new(0, 320, 0, 30), BackgroundColor3 = C(20, 24, 34),
		BackgroundTransparency = 0.2, Text = texto, Font = Enum.Font.FredokaOne, TextSize = 17,
		TextColor3 = cor or C(255, 255, 255), LayoutOrder = ordemAviso }, avisos)
	arredondar(l, 15)
	task.delay(2.4, function()
		if l and l.Parent then
			local tw = TweenService:Create(l, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 })
			tw:Play()
			tw.Completed:Wait()
			l:Destroy()
		end
	end)
end

-- painel central
painel = mk("Frame", { Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.82, 0, 0.82, 0), BackgroundColor3 = C(28, 32, 46) }, gui)
mk("UISizeConstraint", { MaxSize = Vector2.new(420, 340), MinSize = Vector2.new(260, 200) }, painel)
arredondar(painel, 16)
contorno(painel, C(255, 255, 255), 2)
local lblTituloPainel = mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 4),
	Size = UDim2.new(1, -60, 0, 36), Text = "", TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.FredokaOne, TextSize = 22, TextColor3 = C(255, 255, 255) }, painel)
local btnFechar = mk("TextButton", { Position = UDim2.new(1, -42, 0, 6), Size = UDim2.new(0, 32, 0, 32),
	BackgroundColor3 = C(220, 70, 70), Text = "X", Font = Enum.Font.FredokaOne, TextSize = 18,
	TextColor3 = C(255, 255, 255) }, painel)
arredondar(btnFechar, 10)
local conteudo = mk("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 46),
	Size = UDim2.new(1, -20, 1, -56), BorderSizePixel = 0, ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0) }, painel)
mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, conteudo)
ligar(btnFechar.Activated, function() painel.Visible = false; painelAtual = nil end)

local ordemLinha = 0
local function linha(altura)
	ordemLinha += 1
	local f = mk("Frame", { Size = UDim2.new(1, -6, 0, altura or 52), BackgroundColor3 = C(42, 48, 68),
		LayoutOrder = ordemLinha }, conteudo)
	arredondar(f, 10)
	return f
end
local function textoLinha(f, texto, larguraDireita, tam)
	return mk("TextLabel", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -(larguraDireita or 0) - 16, 1, 0), Text = texto, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, TextSize = tam or 14,
		TextColor3 = C(240, 242, 250) }, f)
end
local function botaoLinha(f, texto, cor, largura, aoClicar)
	local b = mk("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, largura or 100, 0, 34), BackgroundColor3 = cor, Text = texto,
		Font = Enum.Font.FredokaOne, TextSize = 14, TextColor3 = C(255, 255, 255), AutoButtonColor = aoClicar ~= nil }, f)
	arredondar(b, 10)
	if aoClicar then ligar(b.Activated, aoClicar) end
	return b
end

local function progressoMissao(m) return math.min(dados[m.campo] or 0, m.alvo) end

local confirmarReset = false
local function construirPainel(nome)
	if nome == "loja" then
		lblTituloPainel.Text = "🛒 Loja de Machados"
		local f = linha(56)
		textoLinha(f, ("🪵 Madeira: %d  →  $%s"):format(dados.madeira, fmt(dados.madeira * CONFIG.PRECO_MADEIRA)), 110)
		botaoLinha(f, "Vender", dados.madeira > 0 and C(60, 170, 90) or C(90, 96, 110), 96, function()
			if dados.madeira > 0 then
				local ganho = dados.madeira * CONFIG.PRECO_MADEIRA
				dados.moedas += ganho
				dados.vendidas += dados.madeira
				aviso("💰 Vendeu " .. dados.madeira .. " madeira por $" .. fmt(ganho), C(255, 226, 90))
				dados.madeira = 0
				atualizarHUD(); salvar(); abrirPainel("loja")
			end
		end)
		for i, mq in ipairs(MACHADOS) do
			local r = linha(56)
			textoLinha(r, mq.nome .. "\nDano: " .. mq.dano .. "x", 120)
			if i == dados.machado then
				botaoLinha(r, "Em uso", C(60, 170, 90), 104)
			elseif i < dados.machado then
				botaoLinha(r, "Possui", C(90, 96, 110), 104)
			elseif i == dados.machado + 1 then
				local pode = dados.moedas >= mq.preco
				botaoLinha(r, "$" .. fmt(mq.preco), pode and C(70, 140, 255) or C(120, 80, 80), 104, function()
					if dados.moedas >= mq.preco then
						dados.moedas -= mq.preco
						dados.machado = i
						atualizarMachadoVisual()
						atualizarHUD(); salvar()
						aviso("✅ Comprou: " .. mq.nome, C(130, 255, 160))
						abrirPainel("loja")
					else
						aviso("Moedas insuficientes!", C(255, 120, 120))
					end
				end)
			else
				botaoLinha(r, "🔒 $" .. fmt(mq.preco), C(70, 74, 90), 104)
			end
		end
	elseif nome == "mochila" then
		lblTituloPainel.Text = "🎒 Mochila"
		local mq = MACHADOS[dados.machado]
		local itens = {
			"Nível: " .. dados.nivel .. "  (" .. tituloDoNivel(dados.nivel) .. ")",
			"XP: " .. dados.xp .. " / " .. xpNecessario(dados.nivel),
			"Moedas: $" .. fmt(dados.moedas),
			"Madeira: " .. fmt(dados.madeira),
			"Árvores derrubadas: " .. fmt(dados.arvores),
			"Madeira vendida: " .. fmt(dados.vendidas),
			"Machado: " .. mq.nome .. " (dano " .. mq.dano .. ")",
		}
		for _, t in ipairs(itens) do textoLinha(linha(36), t, 0, 15) end
	elseif nome == "missoes" then
		lblTituloPainel.Text = "📜 Missões"
		for _, m in ipairs(MISSOES) do
			local f = linha(60)
			local prog = progressoMissao(m)
			textoLinha(f, ("%s\n%d/%d   •   Prêmio: $%s"):format(m.texto, prog, m.alvo, fmt(m.premio)), 112)
			if dados.missoesOk[m.id] then
				botaoLinha(f, "Feito ✔", C(80, 86, 100), 100)
			elseif prog >= m.alvo then
				botaoLinha(f, "Resgatar", C(240, 170, 40), 100, function()
					dados.missoesOk[m.id] = true
					dados.moedas += m.premio
					atualizarHUD(); salvar()
					aviso("🎁 Missão completa! +$" .. fmt(m.premio), C(255, 226, 90))
					abrirPainel("missoes")
				end)
			else
				botaoLinha(f, "Em andamento", C(70, 74, 90), 100)
			end
		end
	elseif nome == "config" then
		lblTituloPainel.Text = "⚙️ Configurações"
		local f1 = linha(52)
		textoLinha(f1, "Cortar automático (AUTO)", 110)
		botaoLinha(f1, dados.auto and "LIGADO" or "DESLIGADO", dados.auto and C(60, 170, 90) or C(120, 80, 80), 104, function()
			dados.auto = not dados.auto
			atualizarHUD(); salvar(); abrirPainel("config")
		end)
		local f2 = linha(52)
		textoLinha(f2, "Velocidade de corrida", 110)
		botaoLinha(f2, VELOCIDADES[dados.vel] .. " ▸", C(70, 140, 255), 104, function()
			dados.vel = dados.vel % #VELOCIDADES + 1
			if rig and rig.hum then rig.hum.WalkSpeed = VELOCIDADES[dados.vel] end
			salvar(); abrirPainel("config")
		end)
		local f3 = linha(52)
		textoLinha(f3, "Hora do dia", 130)
		botaoLinha(f3, HORAS[dados.hora][1], C(70, 140, 255), 120, function()
			dados.hora = dados.hora % #HORAS + 1
			local h = HORAS[dados.hora]
			Lighting.ClockTime = h[2]
			Lighting.Brightness = h[3]
			salvar(); abrirPainel("config")
		end)
		local f4 = linha(52)
		textoLinha(f4, "Resetar progresso", 150)
		botaoLinha(f4, confirmarReset and "Confirmar?" or "Resetar", C(200, 60, 60), 130, function()
			if not confirmarReset then
				confirmarReset = true
				abrirPainel("config")
				task.delay(3, function() confirmarReset = false end)
			else
				confirmarReset = false
				dados = dadosPadrao()
				atualizarMachadoVisual(); atualizarHUD(); salvar()
				aviso("Progresso resetado.", C(255, 160, 160))
				abrirPainel("config")
			end
		end)
	end
end

abrirPainel = function(nome)
	painelAtual = nome
	for _, c in ipairs(conteudo:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	ordemLinha = 0
	painel.Visible = true
	construirPainel(nome)
end

atualizarHUD = function()
	local nec = xpNecessario(dados.nivel)
	lblNivel.Text = ("Lv %d   %d/%d"):format(dados.nivel, dados.xp, nec)
	TweenService:Create(barraXP, TweenInfo.new(0.2), { Size = UDim2.new(math.clamp(dados.xp / nec, 0, 1), 0, 1, 0) }):Play()
	lblMoedas.Text = "$" .. fmt(dados.moedas)
	lblMadeira.Text = "🪵 " .. fmt(dados.madeira)
	btnAuto.BackgroundColor3 = dados.auto and C(60, 180, 95) or C(70, 78, 98)
	btnAuto.Text = dados.auto and "AUTO ✔" or "AUTO"
	slotBorda.Color = equipado and C(90, 170, 255) or C(90, 96, 110)
	lblMachado.Text = MACHADOS[dados.machado].nome
	if rig and rig.tag then
		rig.tag.Nivel.Text = "Level " .. dados.nivel
		rig.tag.Titulo.Text = tituloDoNivel(dados.nivel)
	end
end

----------------------------------------------------------------------
-- Efeitos
----------------------------------------------------------------------
popupMundo = function(pos, texto, cor)
	local p = mk("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Position = pos }, fx)
	local bb = mk("BillboardGui", { Size = UDim2.new(0, 120, 0, 34), AlwaysOnTop = true, LightInfluence = 0 }, p)
	local tl = mk("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = texto,
		TextScaled = true, Font = Enum.Font.FredokaOne, TextColor3 = cor or C(255, 226, 80) }, bb)
	local st = mk("UIStroke", { Thickness = 2, Color = C(20, 20, 20) }, tl)
	TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = pos + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(tl, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	TweenService:Create(st, TweenInfo.new(0.9), { Transparency = 1 }):Play()
	Debris:AddItem(p, 1.0)
end

local function lascas(pos, qtd)
	for i = 1, qtd or 7 do
		local p = mk("Part", { Size = Vector3.new(0.35, 0.35, 0.35), Material = Enum.Material.Wood,
			Color = (i % 2 == 0) and C(238, 222, 190) or C(150, 100, 55), CanQuery = false, CanTouch = false,
			CFrame = CFrame.new(pos + Vector3.new(rnd(-0.6, 0.6), rnd(0, 0.6), rnd(-0.6, 0.6))) * CFrame.Angles(rnd(0, 6), rnd(0, 6), 0) }, fx)
		p.AssemblyLinearVelocity = Vector3.new(rnd(-14, 14), rnd(10, 22), rnd(-14, 14))
		Debris:AddItem(p, 1.6)
	end
end

----------------------------------------------------------------------
-- Arvores (estado local, funciona com mapa de cliente ou de servidor)
----------------------------------------------------------------------
local estado = {}

local function aplicarPose(model, ang)
	local st = estado[model]
	if not st or not model.PrimaryPart then return end
	model:PivotTo(CFrame.new(st.base) * CFrame.Angles(0, st.yaw, 0) * CFrame.Angles(0, 0, -ang)
		* CFrame.Angles(0, -st.yaw, 0) * CFrame.new(0, st.altura / 2, 0))
end

local function animarAngulo(model, de, para, tempo, estilo, direcao, aoFim)
	local st = estado[model]
	if st.tw then st.tw:Cancel() end
	local nv = Instance.new("NumberValue")
	nv.Value = de
	local c = nv.Changed:Connect(function(v) aplicarPose(model, v) end)
	local tw = TweenService:Create(nv, TweenInfo.new(tempo, estilo, direcao), { Value = para })
	st.tw = tw
	tw.Completed:Connect(function(estadoTween)
		c:Disconnect()
		nv:Destroy()
		if estadoTween == Enum.PlaybackState.Completed and aoFim then aoFim() end
	end)
	tw:Play()
end

local function marcadores(model, ligado) -- estrela da arvore dourada
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BillboardGui") then d.Enabled = ligado end
	end
end

local function restaurarArvore(model)
	local st = estado[model]
	if not st then return end
	marcadores(model, true)
	if st.tw then st.tw:Cancel() end
	if model.PrimaryPart then model:PivotTo(st.restCF) end
	for p, o in pairs(st.orig) do
		p.Transparency = o.t
		p.CanCollide = o.c
	end
	st.hp = st.hpMax
	st.viva = true
end

local function reaparecer(model)
	local st = estado[model]
	if not st or parado then return end
	marcadores(model, true)
	if model.PrimaryPart then model:PivotTo(st.restCF) end
	for p, o in pairs(st.orig) do
		p.Transparency = 1
		p.CanCollide = o.c
		TweenService:Create(p, TweenInfo.new(0.8), { Transparency = o.t }):Play()
	end
	st.hp = st.hpMax
	st.viva = true
end

local function ganharXP(v)
	dados.xp += v
	while dados.xp >= xpNecessario(dados.nivel) do
		dados.xp -= xpNecessario(dados.nivel)
		dados.nivel += 1
		local bonus = 20 * dados.nivel
		dados.moedas += bonus
		aviso("⬆️ LEVEL UP! Nível " .. dados.nivel .. "  (+$" .. bonus .. ")", C(120, 255, 170))
	end
end

local function derrubar(model)
	local st = estado[model]
	st.viva = false
	marcadores(model, false)
	local tronco = model:FindFirstChild("Tronco")
	if tronco then tronco.CanCollide = false end

	local mad = model:GetAttribute("Madeira") or 1
	dados.madeira += mad
	dados.arvores += 1
	ganharXP(model:GetAttribute("XP") or 5)
	popupMundo(st.base + Vector3.new(0, 8, 0), "+" .. mad .. " 🪵", C(235, 200, 150))
	atualizarHUD()

	animarAngulo(model, 0, math.rad(90), 1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function()
		lascas(st.base + Vector3.new(0, 1, 0) + Vector3.new(math.cos(-st.yaw), 0, math.sin(-st.yaw)) * 10, 14)
		for p in pairs(st.orig) do
			p.CanCollide = false
			TweenService:Create(p, TweenInfo.new(0.9), { Transparency = 1 }):Play()
		end
		task.delay(CONFIG.RESPAWN_ARVORE, function() reaparecer(model) end)
	end)
	salvar()
end

local function baterArvore(model)
	local st = estado[model]
	if not st or not st.viva then return end
	local dano = MACHADOS[dados.machado].dano
	st.hp -= dano
	local ganho = model:GetAttribute("Moeda") or 2
	dados.moedas += ganho
	local ponto = st.base + Vector3.new(rnd(-0.8, 0.8), rnd(2.5, 4.5), rnd(-0.8, 0.8))
	popupMundo(ponto + Vector3.new(0, 1.5, 0), "+$" .. ganho, C(255, 226, 80))
	lascas(ponto, 6)
	if st.hp <= 0 then
		derrubar(model)
	else
		animarAngulo(model, 0.1, 0, 0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
		atualizarHUD()
	end
end

do
	local pasta = map:FindFirstChild("Arvores")
	if pasta then
		for _, m in ipairs(pasta:GetChildren()) do
			if m:IsA("Model") then
				if not m.PrimaryPart then m.PrimaryPart = m:FindFirstChild("Tronco") end
				if m.PrimaryPart then
					local orig = {}
					for _, d in ipairs(m:GetDescendants()) do
						if d:IsA("BasePart") then orig[d] = { t = d.Transparency, c = d.CanCollide } end
					end
					local altura = m:GetAttribute("AlturaTronco") or 14
					local base = m:GetAttribute("Base") or (m:GetPivot().Position - Vector3.new(0, altura / 2, 0))
					local hp = m:GetAttribute("HP") or 6
					estado[m] = { hp = hp, hpMax = hp, viva = true, base = base, altura = altura,
						yaw = 0, orig = orig, restCF = m:GetPivot() }
				end
			end
		end
	end
end

local function arvoreMaisProxima(maxDist)
	if not rig or not rig.hrp.Parent then return nil end
	local pos = rig.hrp.Position
	local melhor, md = nil, maxDist
	for model, st in pairs(estado) do
		if st.viva then
			local d = (Vector3.new(st.base.X, pos.Y, st.base.Z) - pos).Magnitude
			local raio = (model:GetAttribute("Tipo") == "grande") and 2 or 0
			if d - raio < md then md = d - raio; melhor = model end
		end
	end
	return melhor
end

----------------------------------------------------------------------
-- Personagem: machado, tag, animacao procedural
----------------------------------------------------------------------
local golpe = nil
local machadoModel = nil

local function criarMachado(char)
	local mao = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not mao then return nil end
	local m = mk("Model", { Name = "HLX_Machado" }, nil)
	local function p(nome, tam, cor, mat)
		return mk("Part", { Name = nome, Size = tam, Color = cor, Material = mat or Enum.Material.SmoothPlastic,
			Anchored = false, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true,
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
	end
	local cabo = p("Cabo", Vector3.new(0.3, 0.3, 3.4), C(120, 80, 45), Enum.Material.Wood)
	cabo.CFrame = CFrame.new(0, 0, 0)
	local corpo = p("Cabeca", Vector3.new(0.45, 0.9, 0.9), C(150, 152, 160), Enum.Material.Metal)
	corpo.CFrame = cabo.CFrame * CFrame.new(0, 0, -1.4)
	local lamina = p("Lamina", Vector3.new(0.18, 2.0, 0.6), C(170, 120, 70), Enum.Material.Metal)
	lamina.CFrame = cabo.CFrame * CFrame.new(0, 0.2, -1.8)
	for _, o in ipairs({ corpo, lamina }) do
		mk("WeldConstraint", { Part0 = cabo, Part1 = o }, cabo)
	end
	m.PrimaryPart = cabo
	local ehR6 = (mao.Name == "Right Arm")
	local w = mk("Weld", { Part0 = mao, Part1 = cabo,
		C0 = CFrame.new(0, ehR6 and -0.9 or -0.2, -0.7) }, cabo)
	m.Parent = equipado and char or nil
	return m
end

atualizarMachadoVisual = function()
	if machadoModel then
		local l = machadoModel:FindFirstChild("Lamina")
		if l then l.Color = MACHADOS[dados.machado].cor end
	end
end

equipar = function(v)
	equipado = v
	if machadoModel and rig then
		machadoModel.Parent = v and rig.char or nil
	end
	atualizarHUD()
end

local function juntasDoPersonagem(char)
	local J = {}
	local function f(n) return char:FindFirstChild(n, true) end
	if char:FindFirstChild("UpperTorso") then
		J.raiz = f("Root"); J.cintura = f("Waist"); J.pescoco = f("Neck")
		J.ombroD = f("RightShoulder"); J.cotD = f("RightElbow")
		J.ombroE = f("LeftShoulder"); J.cotE = f("LeftElbow")
		J.quadD = f("RightHip"); J.joeD = f("RightKnee")
		J.quadE = f("LeftHip"); J.joeE = f("LeftKnee")
	else
		J.raiz = f("RootJoint"); J.pescoco = f("Neck")
		J.ombroD = f("Right Shoulder"); J.ombroE = f("Left Shoulder")
		J.quadD = f("Right Hip"); J.quadE = f("Left Hip")
	end
	local rots = {}
	for _, m in pairs(J) do
		if typeof(m) == "Instance" and m:IsA("Motor6D") then
			rots[m] = m.C0 - m.C0.Position
		end
	end
	return J, rots
end

local function pararAnimacoesPadrao(char, hum)
	local an = char:FindFirstChild("Animate")
	if an then an.Disabled = true end
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do tr:Stop(0) end
	end
end

local function configurarPersonagem(char)
	local hum = char:WaitForChild("Humanoid", 10)
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local cabeca = char:WaitForChild("Head", 10)
	if not (hum and hrp and cabeca) then return end
	if hum.RigType == Enum.HumanoidRigType.R15 then
		char:WaitForChild("RightHand", 10); char:WaitForChild("LeftFoot", 10)
	else
		char:WaitForChild("Right Arm", 10); char:WaitForChild("Left Leg", 10)
	end
	task.wait(0.1)

	local J, rots = juntasDoPersonagem(char)
	rig = { char = char, hum = hum, hrp = hrp, J = J, rots = rots, t = 0 }

	pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
	hum.WalkSpeed = VELOCIDADES[dados.vel]
	pararAnimacoesPadrao(char, hum)
	task.delay(0.4, function() if rig and rig.char == char then pararAnimacoesPadrao(char, hum) end end)

	-- tag em cima da cabeca
	local bb = mk("BillboardGui", { Name = "HLX_Tag", Size = UDim2.new(0, 170, 0, 62), StudsOffset = Vector3.new(0, 2.9, 0),
		MaxDistance = 120, LightInfluence = 0 }, cabeca)
	local function tl(nome, y, tam, cor)
		local l = mk("TextLabel", { Name = nome, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, y),
			Size = UDim2.new(1, 0, 0, 20), Text = "", Font = Enum.Font.FredokaOne, TextSize = tam,
			TextColor3 = cor }, bb)
		contornoTexto(l, 1.5)
		return l
	end
	tl("Nivel", 0, 14, C(255, 255, 255))
	tl("Nome", 19, 17, C(255, 255, 255)).Text = player.DisplayName
	tl("Titulo", 40, 14, C(255, 215, 90))
	rig.tag = bb

	machadoModel = criarMachado(char)
	atualizarMachadoVisual()
	atualizarHUD()

	ligar(hum.Died, function() golpe = nil end)
end

-- helper: gira uma junta em relacao ao corpo (independe do C0 de R6/R15)
local function rot(m, cf)
	if m and rig and rig.rots[m] then
		local r0 = rig.rots[m]
		m.Transform = r0:Inverse() * cf * r0
	end
end
local function ease(x) x = math.clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local function lerp(a, b, t) return a + (b - a) * t end

local ANIM = "HLX_Anim"
RunService:BindToRenderStep(ANIM, Enum.RenderPriority.Character.Value + 1, function(dt)
	if not rig or not rig.hum.Parent or rig.hum.Health <= 0 then return end
	local hum, hrp, J = rig.hum, rig.hrp, rig.J
	if hum.Sit then return end

	local vel = hrp.AssemblyLinearVelocity
	local vh = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local noAr = (hum.FloorMaterial == Enum.Material.Air)
	local amp = math.clamp(vh / 14, 0, 1)
	rig.t += dt * (4 + vh * 0.42)
	local s, c = math.sin(rig.t), math.cos(rig.t)
	local agora = os.clock()

	local pernaD, pernaE, bracoD, bracoE = 0, 0, 0, 0
	local joeD, joeE, cotD, cotE = 0, 0, 0.1, 0.1
	local giro, inclina, cabecaY = 0, 0, 0

	if noAr then
		pernaD, pernaE = 0.55, -0.4
		joeD, joeE = -0.2, -0.7
		bracoD, bracoE = 2.4, 2.3
		cotD, cotE = 0.2, 0.2
	else
		pernaD, pernaE = s * 0.9 * amp, -s * 0.9 * amp
		joeD = -math.max(0, c) * 0.9 * amp
		joeE = -math.max(0, -c) * 0.9 * amp
		bracoD, bracoE = -s * 0.8 * amp, s * 0.8 * amp
		cotD = 0.15 + math.max(0, bracoD) * 0.5
		cotE = 0.15 + math.max(0, bracoE) * 0.5
		giro = s * 0.12 * amp
		inclina = -0.09 * amp
		-- respirar parado
		local resp = math.sin(agora * 2) * (1 - amp)
		bracoD += resp * 0.04
		bracoE -= resp * 0.04
		cabecaY = math.sin(agora * 0.7) * 0.08 * (1 - amp)
		-- segurando o machado
		if equipado then
			bracoD = bracoD * 0.35 + 0.55
			cotD = 0.7
		end
	end

	-- animacao de golpe
	if golpe then
		local p = (os.clock() - golpe.t0) / golpe.dur
		local alvoOmbro, alvoCot, tw, li = 0, 0, 0, 0
		if p < 0.4 then
			local e = ease(p / 0.4)
			alvoOmbro = lerp(bracoD, 2.7, e); alvoCot = lerp(cotD, 0.5, e)
			tw = lerp(0, -0.45, e); li = lerp(0, 0.1, e)
		elseif p < 0.6 then
			local e = ease((p - 0.4) / 0.2)
			alvoOmbro = lerp(2.7, 0.3, e); alvoCot = lerp(0.5, 0.15, e)
			tw = lerp(-0.45, 0.5, e); li = lerp(0.1, -0.35, e)
			if not golpe.bateu and p >= 0.55 then
				golpe.bateu = true
				local alvo = golpe.alvo or arvoreMaisProxima(CONFIG.ALCANCE_CORTE)
				if alvo and estado[alvo] and estado[alvo].viva then
					baterArvore(alvo)
				end
			end
		else
			local e = ease((p - 0.6) / 0.4)
			alvoOmbro = lerp(0.3, bracoD, e); alvoCot = lerp(0.15, cotD, e)
			tw = lerp(0.5, 0, e); li = lerp(-0.35, 0, e)
		end
		bracoD, cotD = alvoOmbro, alvoCot
		giro += tw
		inclina += li
		bracoE = lerp(bracoE, 0.6, 0.6)
		if p >= 1 then golpe = nil end
	end

	rot(J.quadD, CFrame.Angles(pernaD, 0, 0))
	rot(J.quadE, CFrame.Angles(pernaE, 0, 0))
	rot(J.joeD, CFrame.Angles(joeD, 0, 0))
	rot(J.joeE, CFrame.Angles(joeE, 0, 0))
	rot(J.ombroD, CFrame.Angles(bracoD, 0, 0))
	rot(J.ombroE, CFrame.Angles(bracoE, 0, 0))
	rot(J.cotD, CFrame.Angles(cotD, 0, 0))
	rot(J.cotE, CFrame.Angles(cotE, 0, 0))
	if J.cintura then
		rot(J.cintura, CFrame.Angles(inclina, giro, 0))
	else
		rot(J.raiz, CFrame.Angles(inclina * 0.5, giro * 0.5, 0))
	end
	rot(J.pescoco, CFrame.Angles(0, cabecaY - giro * 0.6, 0))
end)

iniciarGolpe = function()
	if golpe or not rig or not rig.hum.Parent or rig.hum.Health <= 0 then return end
	if not equipado then equipar(true) end
	local alvo = arvoreMaisProxima(CONFIG.ALCANCE_CORTE)
	golpe = { t0 = os.clock(), dur = 0.55, bateu = false, alvo = alvo }
	if alvo then
		local st = estado[alvo]
		local hp = rig.hrp.Position
		local olhar = Vector3.new(st.base.X, hp.Y, st.base.Z)
		if (olhar - hp).Magnitude > 0.1 then
			rig.hrp.CFrame = CFrame.lookAt(hp, olhar)
		end
		-- a arvore cai para longe do jogador
		st.yaw = math.atan2(-(st.base.Z - hp.Z), st.base.X - hp.X)
	end
end

----------------------------------------------------------------------
-- Entradas
----------------------------------------------------------------------
ligar(btnCortar.Activated, function() iniciarGolpe() end)
ligar(slot.Activated, function() equipar(not equipado) end)
ligar(btnAuto.Activated, function()
	dados.auto = not dados.auto
	atualizarHUD(); salvar()
	aviso(dados.auto and "AUTO ligado: corta sozinho perto das árvores" or "AUTO desligado")
end)

ligar(UserInputService.InputBegan, function(input, processado)
	if processado then return end
	if input.KeyCode == Enum.KeyCode.One then
		equipar(not equipado)
	elseif input.KeyCode == Enum.KeyCode.E then
		iniciarGolpe()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and equipado then
		iniciarGolpe()
	end
end)

local prompt = map:FindFirstChild("PromptLoja", true)
if prompt then
	ligar(prompt.Triggered, function() abrirPainel("loja") end)
end

----------------------------------------------------------------------
-- Loop leve: vender, auto-cortar, salvar
----------------------------------------------------------------------
local zonaVenda = map:FindFirstChild("ZonaVenda", true)
local acc, accSave = 0, 0
ligar(RunService.Heartbeat, function(dt)
	acc += dt
	accSave += dt
	if accSave > 20 then accSave = 0; salvar() end
	if acc < 0.15 then return end
	acc = 0
	if not rig or not rig.hrp.Parent or rig.hum.Health <= 0 then return end

	-- vender ao pisar na area verde
	if zonaVenda and dados.madeira > 0 then
		local d = rig.hrp.Position - zonaVenda.Position
		if math.abs(d.X) < 12 and math.abs(d.Z) < 12 and d.Y < 8 then
			local ganho = dados.madeira * CONFIG.PRECO_MADEIRA
			dados.moedas += ganho
			dados.vendidas += dados.madeira
			popupMundo(rig.hrp.Position + Vector3.new(0, 4, 0), "+$" .. fmt(ganho), C(255, 226, 80))
			aviso("💰 Vendeu " .. dados.madeira .. " madeira por $" .. fmt(ganho), C(255, 226, 90))
			dados.madeira = 0
			atualizarHUD(); salvar()
			if painelAtual then abrirPainel(painelAtual) end
		end
	end

	-- auto cortar
	if dados.auto and not golpe and arvoreMaisProxima(CONFIG.ALCANCE_CORTE - 1) then
		iniciarGolpe()
	end
end)

----------------------------------------------------------------------
-- Inicio
----------------------------------------------------------------------
do
	local h = HORAS[dados.hora]
	Lighting.ClockTime = h[2]
	Lighting.Brightness = h[3]
end

ligar(player.CharacterAdded, function(char)
	task.spawn(configurarPersonagem, char)
end)
if player.Character then
	configurarPersonagem(player.Character)
	local spawn = map:FindFirstChildWhichIsA("SpawnLocation", true)
	if rig and spawn then
		rig.char:PivotTo(spawn.CFrame + Vector3.new(0, 5, 14))
	end
end
atualizarHUD()
aviso("🌲 Bem-vindo ao Harvest Legends X!", C(130, 255, 160))
aviso("Chegue perto de uma árvore e toque em CORTAR", C(255, 255, 255))

----------------------------------------------------------------------
-- Limpeza (re-executar o script remove a versao antiga)
----------------------------------------------------------------------
local function limpar()
	parado = true
	pcall(salvar)
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	pcall(function() RunService:UnbindFromRenderStep(ANIM) end)
	for model in pairs(estado) do pcall(restaurarArvore, model) end
	if rig then
		pcall(function()
			local an = rig.char:FindFirstChild("Animate")
			if an then an.Disabled = false end
			if rig.tag then rig.tag:Destroy() end
			rig.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Automatic
			for _, m in pairs(rig.J) do
				if typeof(m) == "Instance" then m.Transform = CFrame.new() end
			end
		end)
	end
	if machadoModel then machadoModel:Destroy() end
	if gui then gui:Destroy() end
	if fx then fx:Destroy() end
end

if typeof(getgenv) == "function" then
	getgenv().HLX_LIMPAR = limpar
end
