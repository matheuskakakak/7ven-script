--[[
  UM SÓ SCRIPT. Coloque um Script (normal) em ServerScriptService e cole tudo aqui.
  No servidor ele gera mapa/PvP/bases; ele mesmo se copia pro cliente pra criar a interface.
  Configurações (PvP, custos, tamanho do mapa...) ficam na tabela CFG dentro de Servidor().
]]
local RunService = game:GetService("RunService")

local function Cliente()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera
local D = HttpService:JSONDecode(RS:WaitForChild("DadosJogo").Value)
local R = RS:WaitForChild("Remotos")

local BRANCO = Color3.new(1, 1, 1)
local ESCURO = Color3.fromRGB(22, 24, 30)
local CINZA = Color3.fromRGB(55, 60, 75)
local ORDEM_MAT = {"Wood", "Stone", "Iron"}

---------------------------------------------------------------- helpers de UI
local function novo(c, p, pai)
	local o = Instance.new(c)
	for k, v in p do o[k] = v end
	o.Parent = pai
	return o
end
local function canto(o, r) novo("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function botao(txt, pai, pos, tam, cor, cb)
	local b = novo("TextButton", { Text = txt, Position = pos, Size = tam, BackgroundColor3 = cor or CINZA,
		TextColor3 = BRANCO, Font = Enum.Font.GothamBold, TextSize = 14, TextWrapped = true }, pai)
	canto(b)
	if cb then b.Activated:Connect(cb) end
	return b
end
local function fila(pai, y, h, itens)
	local n, bs = #itens, {}
	for i, it in ipairs(itens) do
		bs[i] = botao(it[1], pai, UDim2.new((i - 1) / n, 2, 0, y), UDim2.new(1 / n, -4, 0, h), it[2], it[3])
	end
	return bs
end
local function custoTxt(c)
	local t = {}
	for k, v in c do table.insert(t, D.materiais[k].nome .. " " .. v) end
	return #t > 0 and table.concat(t, " · ") or "grátis"
end

local gui = novo("ScreenGui", { Name = "JogoUI", ResetOnSpawn = false }, plr:WaitForChild("PlayerGui"))

---------------------------------------------------------------- HUD
local hud = novo("Frame", { Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(0, 170, 0, 100),
	BackgroundColor3 = ESCURO, BackgroundTransparency = .25 }, gui)
canto(hud)
for i, k in ipairs(ORDEM_MAT) do
	local l = novo("TextLabel", { Position = UDim2.new(0, 10, 0, (i - 1) * 30 + 6), Size = UDim2.new(1, -20, 0, 28),
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold,
		TextSize = 18, TextColor3 = Color3.fromRGB(table.unpack(D.materiais[k].cor)):Lerp(BRANCO, .5) }, hud)
	local function up() l.Text = D.materiais[k].nome .. ": " .. (plr:GetAttribute(k) or 0) end
	plr:GetAttributeChangedSignal(k):Connect(up); up()
end

local pvpBtn = botao("", gui, UDim2.new(0, 10, 0, 118), UDim2.new(0, 170, 0, 32), nil, function() R.AlternarPvP:FireServer() end)
local function pvpTxt()
	local on = workspace:GetAttribute("PvP") == true
	pvpBtn.Text = "PvP: " .. (on and "LIGADO" or "DESLIGADO")
	pvpBtn.BackgroundColor3 = on and Color3.fromRGB(170, 50, 50) or Color3.fromRGB(50, 130, 70)
end
workspace:GetAttributeChangedSignal("PvP"):Connect(pvpTxt); pvpTxt()

local aviso = novo("TextLabel", { AnchorPoint = Vector2.new(.5, 0), Position = UDim2.new(.5, 0, 0, 12),
	Size = UDim2.new(.9, 0, 0, 38), BackgroundColor3 = ESCURO, BackgroundTransparency = .15, TextColor3 = BRANCO,
	Font = Enum.Font.GothamBold, TextSize = 16, TextWrapped = true, Visible = false }, gui)
canto(aviso); novo("UISizeConstraint", { MaxSize = Vector2.new(420, 60) }, aviso)
local avisoId = 0
local function notificar(t)
	avisoId += 1; local id = avisoId
	aviso.Text = t; aviso.Visible = true
	task.delay(3, function() if id == avisoId then aviso.Visible = false end end)
end
R.Aviso.OnClientEvent:Connect(notificar)

local mira = novo("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, 0), Size = UDim2.new(0, 8, 0, 8),
	BackgroundColor3 = BRANCO, Visible = false }, gui)
canto(mira, 4)

---------------------------------------------------------------- MENU CRIAR (forja)
local painel = novo("Frame", { AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, 0),
	Size = UDim2.new(.92, 0, .7, 0), BackgroundColor3 = ESCURO, Visible = false }, gui)
canto(painel, 12); novo("UISizeConstraint", { MaxSize = Vector2.new(430, 380) }, painel)
novo("TextLabel", { Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -70, 0, 32), BackgroundTransparency = 1,
	Text = "Criar / Forjar", TextColor3 = BRANCO, Font = Enum.Font.GothamBold, TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left }, painel)
botao("X", painel, UDim2.new(1, -46, 0, 6), UDim2.new(0, 38, 0, 32), Color3.fromRGB(150, 50, 50), function() painel.Visible = false end)
local lista = novo("ScrollingFrame", { Position = UDim2.new(0, 8, 0, 46), Size = UDim2.new(1, -16, 1, -54),
	BackgroundTransparency = 1, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, painel)
novo("UIListLayout", { Padding = UDim.new(0, 6) }, lista)
for _, r in D.receitas do
	local linha = novo("Frame", { Size = UDim2.new(1, -8, 0, 70), BackgroundColor3 = CINZA }, lista); canto(linha)
	local extra = (r.dano and ("Dano " .. r.dano .. " · ") or "") .. (r.forja and "precisa de Forja" or "sem Forja")
	novo("TextLabel", { Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -100, 0, 22), BackgroundTransparency = 1,
		Text = r.nome, TextColor3 = BRANCO, Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, linha)
	novo("TextLabel", { Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -100, 0, 40), BackgroundTransparency = 1,
		Text = custoTxt(r.custo) .. "\n" .. extra, TextColor3 = Color3.fromRGB(200, 200, 210), Font = Enum.Font.Gotham,
		TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, linha)
	botao("Criar", linha, UDim2.new(1, -84, 0, 15), UDim2.new(0, 76, 0, 40), Color3.fromRGB(50, 130, 70), function() R.Criar:FireServer(r.id) end)
end

---------------------------------------------------------------- MODO CONSTRUÇÃO
local modo, formaSel, matSel, rot, yOff = nil, D.formas[1], "Wood", 0, 0
local ghost, ultimaPos, valido, alvo
local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude
local hl = novo("Highlight", { FillColor = Color3.fromRGB(255, 60, 60), FillTransparency = .5, Enabled = false }, workspace)

local build = novo("Frame", { AnchorPoint = Vector2.new(.5, 1), Position = UDim2.new(.5, 0, 1, -8),
	Size = UDim2.new(.96, 0, 0, 152), BackgroundColor3 = ESCURO, BackgroundTransparency = .1, Visible = false }, gui)
canto(build, 12); novo("UISizeConstraint", { MaxSize = Vector2.new(560, 152) }, build)
local info = novo("TextLabel", { Position = UDim2.new(0, 8, 0, 90), Size = UDim2.new(1, -16, 0, 18), BackgroundTransparency = 1,
	TextColor3 = BRANCO, Font = Enum.Font.Gotham, TextSize = 14 }, build)

local formaBtns, matBtns = {}, {}
local scroll = novo("ScrollingFrame", { Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 0, 40), BackgroundTransparency = 1,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X }, build)
novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4) }, scroll)

local function pintar()
	for id, b in formaBtns do b.BackgroundColor3 = (id == formaSel.id) and Color3.fromRGB(60, 120, 200) or CINZA end
	for k, b in matBtns do b.BackgroundColor3 = (k == matSel) and Color3.fromRGB(60, 120, 200) or CINZA end
	local c = formaSel.fixo or { [matSel] = formaSel.custo }
	info.Text = (modo == "apagar") and "Modo APAGAR: mire numa peça sua e toque em Apagar"
		or (formaSel.nome .. " — " .. custoTxt(c))
end
local function refazerGhost()
	if ghost then ghost:Destroy(); ghost = nil end
	if modo ~= "construir" then return end
	ghost = novo(formaSel.tipo == "Wedge" and "WedgePart" or "Part", { Size = Vector3.new(table.unpack(formaSel.tam)),
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = .5,
		Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(80, 220, 120) }, workspace)
end
local btnApagar
local function setModo(m)
	modo = m; build.Visible = m ~= nil; mira.Visible = m ~= nil; hl.Enabled = false; alvo = nil
	if m then
		local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if h then h:UnequipTools() end
	end
	if btnApagar then btnApagar.Text = (m == "apagar") and "Voltar" or "Apagar" end
	refazerGhost(); pintar()
end

for _, f in D.formas do
	formaBtns[f.id] = botao(f.nome, scroll, UDim2.new(), UDim2.new(0, 96, 1, 0), nil, function()
		formaSel = f; if modo == "apagar" then setModo("construir") else refazerGhost() end; pintar()
	end)
end
local mb = {}
for _, k in ORDEM_MAT do mb[#mb + 1] = { D.materiais[k].nome, nil, function() matSel = k; pintar() end } end
local mbs = fila(build, 50, 34, mb)
for i, k in ORDEM_MAT do matBtns[k] = mbs[i] end

local function agir()
	if modo == "construir" then
		if ultimaPos and valido then R.Construir:FireServer(formaSel.id, matSel, ultimaPos, rot)
		else notificar("Muito longe! Chegue mais perto.") end
	elseif modo == "apagar" and alvo then
		R.Remover:FireServer(alvo)
	end
end
local acoes = fila(build, 112, 34, {
	{ "Girar", nil, function() rot = (rot + 15) % 360 end },
	{ "▲", nil, function() yOff += 2 end },
	{ "▼", nil, function() yOff -= 2 end },
	{ "Apagar", nil, function() setModo(modo == "apagar" and "construir" or "apagar") end },
	{ "Colocar", Color3.fromRGB(50, 130, 70), agir },
	{ "Sair", Color3.fromRGB(150, 50, 50), function() setModo(nil) end },
})
btnApagar = acoes[4]

local function suporte(n)
	local l = CFrame.Angles(0, math.rad(rot), 0):VectorToObjectSpace(n)
	local s = Vector3.new(table.unpack(formaSel.tam))
	return (math.abs(l.X) * s.X + math.abs(l.Y) * s.Y + math.abs(l.Z) * s.Z) / 2
end
local function snap(v, g) return math.floor(v / g + .5) * g end

RunService.RenderStepped:Connect(function()
	if not modo then return end
	local vp = cam.ViewportSize
	local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
	local ign = { plr.Character }
	if ghost then table.insert(ign, ghost) end
	params.FilterDescendantsInstances = ign
	local res = workspace:Raycast(ray.Origin, ray.Direction * 150, params)
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if modo == "apagar" then
		alvo = nil; hl.Enabled = false
		if res then
			local p = res.Instance
			if not p:GetAttribute("Peca") and p.Parent:IsA("BasePart") then p = p.Parent end
			if p:GetAttribute("Peca") and p:GetAttribute("Dono") == plr.UserId then alvo = p; hl.Adornee = p; hl.Enabled = true end
		end
		return
	end
	if not ghost then return end
	local ponto, n = ray.Origin + ray.Direction * 35, Vector3.yAxis
	if res then ponto, n = res.Position, res.Normal end
	local pos = ponto + n * suporte(n) + Vector3.new(0, yOff, 0)
	pos = Vector3.new(snap(pos.X, 2), snap(pos.Y, 1), snap(pos.Z, 2))
	ghost.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(rot), 0)
	ultimaPos = pos
	valido = root ~= nil and (pos - root.Position).Magnitude <= 70
	ghost.Color = valido and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(230, 70, 70)
end)

---------------------------------------------------------------- BOTÕES LATERAIS + TECLAS
local function alternarCriar() painel.Visible = not painel.Visible end
local function alternarBuild() setModo(modo and nil or "construir") end
local lado = novo("Frame", { AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.new(0, 110, 0, 100),
	BackgroundTransparency = 1 }, gui)
botao("Criar\n(C)", lado, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 46), Color3.fromRGB(190, 120, 40), alternarCriar)
botao("Construir\n(B)", lado, UDim2.new(0, 0, 0, 54), UDim2.new(1, 0, 0, 46), Color3.fromRGB(60, 120, 200), alternarBuild)

UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.C then alternarCriar()
	elseif i.KeyCode == Enum.KeyCode.B then alternarBuild()
	elseif i.KeyCode == Enum.KeyCode.R and modo then rot = (rot + 15) % 360
	elseif i.KeyCode == Enum.KeyCode.E and modo then yOff += 2
	elseif i.KeyCode == Enum.KeyCode.Q and modo then yOff -= 2
	elseif i.UserInputType == Enum.UserInputType.MouseButton1 and modo then agir() end
end)

pintar()
notificar("Corte árvores e minere pedras! Depois crie uma espada e coloque sua Bandeira de Base.")
end

local function Servidor()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CS = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

---------------------------------------------------------------- CONFIG (edite aqui)
local CFG = {
	PVP_PADRAO = true,        -- false = PvP começa desligado
	SEMENTE = os.time(),      -- troque por um número fixo para o mesmo mapa sempre
	TAMANHO = 480,            -- tamanho da ilha
	ZONA_SEGURA = 45,         -- raio do spawn onde não existe PvP nem construção
	RAIO_BASE = 70,           -- território de cada bandeira de base
	DIST_ENTRE_BASES = 160,   -- distância mínima entre bandeiras
	REEMBOLSO = 0.5,          -- % devolvida ao apagar uma peça
	ARVORES = 260, PEDRAS = 110, FERRO = 50,
}

---------------------------------------------------------------- DADOS
local MATERIAIS = {
	Wood  = { nome = "Madeira", mat = "Wood",        cor = {156,110,64},  vida = 150 },
	Stone = { nome = "Pedra",   mat = "Cobblestone", cor = {125,125,130}, vida = 350 },
	Iron  = { nome = "Ferro",   mat = "Metal",       cor = {95,100,112},  vida = 700 },
}
local FORMAS = {
	{ id="Bandeira", nome="Bandeira de Base", tam={1,14,1}, fixo={} },
	{ id="Bloco",  nome="Bloco",  tam={4,4,4}, custo=2 },
	{ id="Chao",   nome="Chão",   tam={8,2,8}, custo=4 },
	{ id="Parede", nome="Parede", tam={8,8,2}, custo=4 },
	{ id="Pilar",  nome="Pilar",  tam={2,8,2}, custo=2 },
	{ id="Rampa",  nome="Rampa",  tam={8,8,8}, custo=5, tipo="Wedge" },
	{ id="Forja",  nome="Forja",  tam={6,5,6}, fixo={ Stone=20, Wood=5 } },
}
local RECEITAS = {
	{ id="EspMadeira", nome="Espada de Madeira", tipo="arma", custo={Wood=8}, forja=false, dano=15, cor={170,120,70}, desc="Sua primeira arma." },
	{ id="Picareta", nome="Picareta", tipo="item", custo={Wood=5, Stone=8}, forja=false, desc="Permite minerar Ferro." },
	{ id="EspPedra", nome="Espada de Pedra", tipo="arma", custo={Wood=5, Stone=14}, forja=true, dano=26, cor={140,140,145}, desc="Precisa estar perto de uma Forja." },
	{ id="EspFerro", nome="Espada de Ferro", tipo="arma", custo={Wood=5, Iron=12}, forja=true, dano=40, cor={200,205,215}, desc="Precisa estar perto de uma Forja." },
	{ id="EspLenda", nome="Espada Lendária", tipo="arma", custo={Stone=20, Iron=30}, forja=true, dano=62, cor={90,220,255}, desc="Precisa estar perto de uma Forja." },
}
local REC = {
	Wood  = { item="Wood",  min=3, max=5, respawn=40 },
	Stone = { item="Stone", min=3, max=5, respawn=50 },
	Iron  = { item="Iron",  min=2, max=4, respawn=70, precisa="Picareta" },
}
local formaPorId, recPorId = {}, {}
for _, f in FORMAS do formaPorId[f.id] = f end
for _, r in RECEITAS do recPorId[r.id] = r end

---------------------------------------------------------------- ESTADO / REMOTOS
Players.CharacterAutoLoads = false
workspace:SetAttribute("PvP", CFG.PVP_PADRAO)
local rng = Random.new(CFG.SEMENTE)
local owned, flags, ultimoAtaque = {}, {}, {}
local pronto = false

local construcoes = Instance.new("Folder"); construcoes.Name = "Construcoes"; construcoes.Parent = workspace
local recursos = Instance.new("Folder"); recursos.Name = "Recursos"; recursos.Parent = workspace

local pasta = Instance.new("Folder"); pasta.Name = "Remotos"; pasta.Parent = RS
local R = {}
for _, n in {"Criar","Construir","Remover","AlternarPvP","Aviso"} do
	local e = Instance.new("RemoteEvent"); e.Name = n; e.Parent = pasta; R[n] = e
end
local dv = Instance.new("StringValue"); dv.Name = "DadosJogo"
dv.Value = HttpService:JSONEncode({ materiais = MATERIAIS, formas = FORMAS, receitas = RECEITAS })
dv.Parent = RS
-- copia este mesmo script para rodar no CLIENTE (interface)
local copia = script:Clone(); copia.Name = "JogoCliente"
copia.RunContext = Enum.RunContext.Client; copia.Parent = RS

Lighting.ClockTime = 14; Lighting.Brightness = 3
Instance.new("Atmosphere", Lighting).Density = 0.25

---------------------------------------------------------------- HELPERS
local function aviso(plr, txt) R.Aviso:FireClient(plr, txt) end
local function raiz(plr) return plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
local function horiz(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
local function zonaSegura(v) return Vector3.new(v.X, 0, v.Z).Magnitude < CFG.ZONA_SEGURA end
local function pvpLigado() return workspace:GetAttribute("PvP") == true end
local function tem(plr, c) for k, v in c do if (plr:GetAttribute(k) or 0) < v then return false end end return true end
local function pagar(plr, c)
	if not tem(plr, c) then return false end
	for k, v in c do plr:SetAttribute(k, plr:GetAttribute(k) - v) end
	return true
end
local function ehAdmin(plr)
	return RunService:IsStudio() or plr.UserId == game.CreatorId
		or (game.PrivateServerOwnerId ~= 0 and plr.UserId == game.PrivateServerOwnerId)
end
local function parte(props, pai)
	local o = Instance.new("Part"); o.Anchored = true; o.TopSurface = Enum.SurfaceType.Smooth
	for k, v in props do o[k] = v end
	o.Parent = pai; return o
end

---------------------------------------------------------------- MAPA (terreno procedural)
local T = workspace.Terrain; T:Clear()
local meio, passo = CFG.TAMANHO / 2, 8
local ox, oz = rng:NextNumber(0, 1000), rng:NextNumber(0, 1000)
local function altura(x, z)
	local d = math.sqrt(x * x + z * z) / meio
	local h = 10 + math.noise(x/110 + ox + .31, z/110 + oz + .17) * 38
		+ math.noise(x/35 + ox + .5, z/35 + oz + .5) * 5 - (d ^ 3) * 36
	local plano = math.clamp(1 - d * 6, 0, 1)
	return h * (1 - plano) + 12 * plano
end
T:FillBlock(CFrame.new(0, -8, 0), Vector3.new(CFG.TAMANHO + 16, 16, CFG.TAMANHO + 16), Enum.Material.Water)
for x = -meio, meio, passo do
	for z = -meio, meio, passo do
		local h = altura(x, z)
		local topo = math.max(h, -8)
		local mat = h < 1.5 and Enum.Material.Sand or h < 20 and Enum.Material.Grass
			or h < 30 and Enum.Material.Rock or Enum.Material.Snow
		local esp = topo + 24
		T:FillBlock(CFrame.new(x, -24 + esp / 2, z), Vector3.new(passo, esp, passo), mat)
	end
	task.wait()
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = {T}; rp.IgnoreWater = true
local function chao(x, z) return workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), rp) end

-- Spawn + zona segura
local r0 = chao(0, 0)
local y0 = r0 and r0.Position.Y or 12
local sp = Instance.new("SpawnLocation")
sp.Size = Vector3.new(12, 1, 12); sp.Position = Vector3.new(0, y0 + .5, 0); sp.Anchored = true
sp.Neutral = true; sp.Duration = 0; sp.Color = Color3.fromRGB(255, 205, 80); sp.Parent = workspace
local anel = parte({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(.5, CFG.ZONA_SEGURA * 2, CFG.ZONA_SEGURA * 2),
	CFrame = CFrame.new(0, y0 + .3, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon,
	Color = Color3.fromRGB(80, 200, 255), Transparency = .8, CanCollide = false, CanQuery = false, CanTouch = false }, workspace)
anel.Name = "ZonaSegura"

---------------------------------------------------------------- RECURSOS
local function coletar(plr, m, tipo)
	local r = REC[tipo]
	if m:GetAttribute("Coletado") then return end
	if r.precisa and not (owned[plr] and owned[plr][r.precisa]) then
		aviso(plr, "Você precisa de uma " .. r.precisa .. " (menu Criar)."); return
	end
	m:SetAttribute("Coletado", true)
	local q = rng:NextInteger(r.min, r.max)
	plr:SetAttribute(r.item, (plr:GetAttribute(r.item) or 0) + q)
	aviso(plr, "+" .. q .. " " .. MATERIAIS[r.item].nome)
	local cf = m:GetPivot(); m:PivotTo(cf - Vector3.new(0, 90, 0))
	task.delay(r.respawn, function() m:PivotTo(cf); m:SetAttribute("Coletado", nil) end)
end
local function prompt(m, pai, acao, obj, tipo)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = acao; pp.ObjectText = obj; pp.HoldDuration = .8
	pp.MaxActivationDistance = 10; pp.RequiresLineOfSight = false; pp.Parent = pai
	pp.Triggered:Connect(function(plr) coletar(plr, m, tipo) end)
end
local function arvore(p)
	local m = Instance.new("Model"); m.Name = "Árvore"
	local t = parte({ Size = Vector3.new(2, 10, 2), Position = p + Vector3.new(0, 4.5, 0), Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45) }, m)
	parte({ Shape = Enum.PartType.Ball, Size = Vector3.new(11, 10, 11), Position = p + Vector3.new(0, 12, 0), Material = Enum.Material.Grass, Color = Color3.fromRGB(45, 130, 55), CanCollide = false }, m)
	m.PrimaryPart = t; prompt(m, t, "Cortar", "Árvore", "Wood"); m.Parent = recursos
end
local function pedra(p)
	local m = Instance.new("Model"); m.Name = "Pedra"
	local b = parte({ Size = Vector3.new(rng:NextNumber(5, 7), rng:NextNumber(3.5, 5), rng:NextNumber(5, 7)),
		CFrame = CFrame.new(p + Vector3.new(0, 1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(125, 125, 130) }, m)
	m.PrimaryPart = b; prompt(m, b, "Minerar", "Pedra", "Stone"); m.Parent = recursos
end
local function ferro(p)
	local m = Instance.new("Model"); m.Name = "Minério de Ferro"
	local b = parte({ Size = Vector3.new(6, 4, 6), Position = p + Vector3.new(0, 1.5, 0), Material = Enum.Material.Slate, Color = Color3.fromRGB(95, 90, 95) }, m)
	for _ = 1, 3 do
		parte({ Size = Vector3.new(1.6, 1.6, 1.6), Material = Enum.Material.Metal, Color = Color3.fromRGB(215, 150, 110),
			CFrame = CFrame.new(p + Vector3.new(rng:NextNumber(-2, 2), 3.5, rng:NextNumber(-2, 2))) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0) }, m)
	end
	m.PrimaryPart = b; prompt(m, b, "Minerar", "Ferro (precisa Picareta)", "Iron"); m.Parent = recursos
end
local function espalhar(n, minY, maxY, fn)
	local c, t = 0, 0
	while c < n and t < n * 25 do
		t += 1
		local x, z = rng:NextNumber(-meio + 20, meio - 20), rng:NextNumber(-meio + 20, meio - 20)
		if Vector3.new(x, 0, z).Magnitude > CFG.ZONA_SEGURA + 10 then
			local r = chao(x, z)
			if r and r.Position.Y >= minY and r.Position.Y <= maxY and r.Normal.Y > .8 then fn(r.Position); c += 1 end
		end
	end
end
espalhar(CFG.ARVORES, 3, 22, arvore)
espalhar(CFG.PEDRAS, 3, 32, pedra)
espalhar(CFG.FERRO, 14, 50, ferro)

---------------------------------------------------------------- CONSTRUÇÃO / BASES
local function destruir(p)
	if p:GetAttribute("Tipo") == "Bandeira" then flags[p:GetAttribute("Dono")] = nil end
	p:Destroy()
end
local function danificar(p, d)
	local v = (p:GetAttribute("Vida") or 0) - d
	if v <= 0 then destruir(p) else p:SetAttribute("Vida", v) end
end
local function criarPeca(forma, matId, cf, plr, custo)
	local m = MATERIAIS[matId]
	local p = Instance.new(forma.tipo == "Wedge" and "WedgePart" or "Part")
	p.Anchored = true; p.Size = Vector3.new(table.unpack(forma.tam)); p.CFrame = cf
	p.Material = Enum.Material[m.mat]; p.Color = Color3.fromRGB(table.unpack(m.cor))
	p:SetAttribute("Peca", true); p:SetAttribute("Dono", plr.UserId); p:SetAttribute("Tipo", forma.id)
	p:SetAttribute("Vida", m.vida); p:SetAttribute("Custo", HttpService:JSONEncode(custo))
	if forma.id == "Forja" then
		p.Material = Enum.Material.Brick; p.Color = Color3.fromRGB(70, 60, 60)
		local f = Instance.new("Fire"); f.Size = 8; f.Parent = p
		CS:AddTag(p, "Forja")
	elseif forma.id == "Bandeira" then
		p.Material = Enum.Material.Wood; p.Color = Color3.fromRGB(90, 70, 50)
		local b = Instance.new("Part"); b.Anchored = true; b.CanCollide = false; b.Size = Vector3.new(5, 3, .3)
		b.Color = Color3.fromHSV((plr.UserId % 360) / 360, .7, .9); b.CFrame = cf * CFrame.new(2.5, 5, 0); b.Parent = p
		local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 180, 0, 30); bb.StudsOffset = Vector3.new(0, 10, 0)
		bb.AlwaysOnTop = true; bb.Parent = p
		local tl = Instance.new("TextLabel"); tl.Size = UDim2.new(1, 0, 1, 0); tl.BackgroundTransparency = 1
		tl.TextColor3 = Color3.new(1, 1, 1); tl.TextStrokeTransparency = 0; tl.Font = Enum.Font.GothamBold; tl.TextScaled = true
		tl.Text = "Base de " .. plr.DisplayName; tl.Parent = bb
		flags[plr.UserId] = p
	end
	p.Parent = construcoes
end

R.Construir.OnServerEvent:Connect(function(plr, formaId, matId, pos, rotY)
	if typeof(formaId) ~= "string" or typeof(matId) ~= "string" or typeof(pos) ~= "Vector3" or typeof(rotY) ~= "number" then return end
	local forma, mat, root = formaPorId[formaId], MATERIAIS[matId], raiz(plr)
	if not forma or not mat or not root then return end
	if (pos - root.Position).Magnitude > 75 then return end
	if zonaSegura(pos) then aviso(plr, "Não pode construir na zona segura."); return end
	rotY = math.floor(rotY / 15 + .5) * 15
	if forma.id == "Bandeira" then
		if flags[plr.UserId] then aviso(plr, "Você já tem uma base. Apague a bandeira para mudar."); return end
		for _, f in flags do
			if horiz(f.Position, pos) < CFG.DIST_ENTRE_BASES then aviso(plr, "Perto demais de outra base."); return end
		end
	else
		local f = flags[plr.UserId]
		if not f then aviso(plr, "Coloque sua Bandeira de Base primeiro!"); return end
		if horiz(f.Position, pos) > CFG.RAIO_BASE then aviso(plr, "Fora do território da sua base."); return end
	end
	local custo = forma.fixo or { [matId] = forma.custo }
	if not pagar(plr, custo) then aviso(plr, "Recursos insuficientes."); return end
	criarPeca(forma, matId, CFrame.new(pos) * CFrame.Angles(0, math.rad(rotY), 0), plr, custo)
end)

R.Remover.OnServerEvent:Connect(function(plr, p)
	if typeof(p) ~= "Instance" or not p:IsA("BasePart") or p.Parent ~= construcoes then return end
	if p:GetAttribute("Dono") ~= plr.UserId then return end
	local root = raiz(plr)
	if not root or (p.Position - root.Position).Magnitude > 80 then return end
	local ok, c = pcall(HttpService.JSONDecode, HttpService, p:GetAttribute("Custo"))
	if ok then
		for k, v in c do plr:SetAttribute(k, (plr:GetAttribute(k) or 0) + math.floor(v * CFG.REEMBOLSO)) end
	end
	destruir(p)
end)

---------------------------------------------------------------- CRAFTING / ARMAS / PVP
local function pertoForja(plr)
	local root = raiz(plr); if not root then return false end
	for _, f in CS:GetTagged("Forja") do
		if (f.Position - root.Position).Magnitude <= 22 then return true end
	end
	return false
end

local function atacar(plr, rec)
	local char = plr.Character
	local root, hum = raiz(plr), char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	if os.clock() - (ultimoAtaque[plr] or 0) < .55 then return end
	ultimoAtaque[plr] = os.clock()
	local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Exclude; op.FilterDescendantsInstances = {char}
	local partes = workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(0, 0, -4.5), Vector3.new(8, 7, 8), op)
	local feitos = {}
	for _, p in partes do
		local m = p:FindFirstAncestorOfClass("Model")
		local h = m and m:FindFirstChildOfClass("Humanoid")
		if h then
			if not feitos[h] and h.Health > 0 then
				feitos[h] = true
				local alvo = Players:GetPlayerFromCharacter(m)
				if alvo then
					if pvpLigado() and not zonaSegura(root.Position) and not zonaSegura(m:GetPivot().Position) then
						h:TakeDamage(rec.dano)
					end
				else
					h:TakeDamage(rec.dano)
				end
			end
		else
			local peca = p:GetAttribute("Peca") and p or (p.Parent:IsA("BasePart") and p.Parent:GetAttribute("Peca") and p.Parent)
			if peca and not feitos[peca] and peca.Parent == construcoes then
				feitos[peca] = true
				if peca:GetAttribute("Dono") ~= plr.UserId and pvpLigado() then danificar(peca, rec.dano) end
			end
		end
	end
end

local function criarArma(plr, rec)
	local t = Instance.new("Tool"); t.Name = rec.nome; t.CanBeDropped = false; t.ToolTip = "Dano " .. rec.dano
	t.GripForward = Vector3.new(-1, 0, 0); t.GripPos = Vector3.new(0, 0, -1.5)
	t.GripRight = Vector3.new(0, 1, 0); t.GripUp = Vector3.new(0, 0, 1)
	local h = Instance.new("Part"); h.Name = "Handle"; h.Size = Vector3.new(.4, .9, 4.2)
	h.Material = Enum.Material.Metal; h.Color = Color3.fromRGB(table.unpack(rec.cor)); h.Parent = t
	local g = Instance.new("Part"); g.Size = Vector3.new(1.8, .5, .5); g.CFrame = CFrame.new(0, 0, 1.2)
	g.Color = Color3.fromRGB(80, 55, 35); g.Material = Enum.Material.Wood; g.CanCollide = false; g.Massless = true; g.Parent = t
	local w = Instance.new("WeldConstraint"); w.Part0 = h; w.Part1 = g; w.Parent = g
	t.Activated:Connect(function() atacar(plr, rec) end)
	return t
end
local function darArmas(plr)
	local bp = plr:WaitForChild("Backpack")
	for _, r in RECEITAS do
		if r.tipo == "arma" and owned[plr] and owned[plr][r.id] and not bp:FindFirstChild(r.nome)
			and not (plr.Character and plr.Character:FindFirstChild(r.nome)) then
			criarArma(plr, r).Parent = bp
		end
	end
end

R.Criar.OnServerEvent:Connect(function(plr, id)
	local r = recPorId[id]; if not r or not owned[plr] then return end
	if owned[plr][id] then aviso(plr, "Você já tem isso."); return end
	if r.forja and not pertoForja(plr) then aviso(plr, "Chegue perto de uma Forja!"); return end
	if not pagar(plr, r.custo) then aviso(plr, "Recursos insuficientes."); return end
	owned[plr][id] = true
	if r.tipo == "arma" then darArmas(plr); aviso(plr, r.nome .. " criada!")
	else aviso(plr, r.nome .. " criada! Agora você pode minerar Ferro.") end
end)

R.AlternarPvP.OnServerEvent:Connect(function(plr)
	if not ehAdmin(plr) then aviso(plr, "Só o dono do servidor pode alternar o PvP."); return end
	workspace:SetAttribute("PvP", not pvpLigado())
	aviso(plr, pvpLigado() and "PvP LIGADO" or "PvP DESLIGADO")
end)

---------------------------------------------------------------- JOGADORES
local function entrou(plr)
	owned[plr] = {}
	for _, k in {"Wood", "Stone", "Iron"} do plr:SetAttribute(k, 0) end
	plr.CharacterAdded:Connect(function(char)
		local f = flags[plr.UserId]
		if f and f.Parent then task.wait(.1); char:PivotTo(CFrame.new(f.Position + Vector3.new(5, 5, 0))) end
		darArmas(plr)
	end)
	if pronto then plr:LoadCharacter() end
end
Players.PlayerAdded:Connect(entrou)
Players.PlayerRemoving:Connect(function(plr)
	owned[plr] = nil; ultimoAtaque[plr] = nil
	for _, p in construcoes:GetChildren() do
		if p:GetAttribute("Dono") == plr.UserId then destruir(p) end
	end
end)
for _, plr in Players:GetPlayers() do entrou(plr) end

pronto = true
Players.CharacterAutoLoads = true
for _, plr in Players:GetPlayers() do plr:LoadCharacter() end
end

if RunService:IsClient() then Cliente() else Servidor() end
