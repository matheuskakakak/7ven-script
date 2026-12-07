-- VISION HUB | ESP + Aim (menu azul e preto)
-- Funciona como LocalScript ou via loadstring(game:HttpGet("LINK_RAW"))()
-- Créditos: kikobots | Discord: https://discord.gg/hC9sUpvfB

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local meuJogador = Players.LocalPlayer
local playerGui = meuJogador:WaitForChild("PlayerGui")

local DISCORD = "https://discord.gg/hC9sUpvfB"

------------------------------------------------------------
-- Se o script for executado de novo, fecha a versão antiga
------------------------------------------------------------
local env = (getgenv and getgenv()) or _G
if env.SEVEN_DESCARREGAR then pcall(env.SEVEN_DESCARREGAR) end

local ativo = true
local conexoes = {}
local function conectar(sinal, fn)
	local c = sinal:Connect(fn)
	table.insert(conexoes, c)
	return c
end
local descarregar -- definida no fim

------------------------------------------------------------
-- CORES
------------------------------------------------------------
local MARINHO = Color3.fromRGB(10, 36, 135)    -- azul marinho: ESP, FOV, barra de vida
local ACENTO = Color3.fromRGB(48, 118, 255)    -- azul do menu (toggles, sliders, detalhes)
local PRETO = Color3.fromRGB(4, 5, 10)
local AZUL_FUNDO = Color3.fromRGB(16, 62, 185) -- azul que "sobe" no fundo do menu
local BORDA = Color3.fromRGB(60, 100, 210)
local TRILHO_OFF = Color3.fromRGB(36, 40, 56)
local TEXTO = Color3.fromRGB(240, 244, 255)
local MUTE = Color3.fromRGB(140, 154, 186)

local function arredondar(obj, raio)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, raio)
	c.Parent = obj
end

local function borda(obj, cor, transp, espessura)
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = espessura or 1
	s.Transparency = transp or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function texto(pai, txt, tam, cor, bold, centro)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Text = txt
	t.TextSize = tam
	t.TextColor3 = cor
	t.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	t.TextXAlignment = centro and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
	t.Parent = pai
	return t
end

-- Preto em cima descendo, azul embaixo subindo
local function degradeAzulPreto()
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PRETO),
		ColorSequenceKeypoint.new(0.35, PRETO),
		ColorSequenceKeypoint.new(1, AZUL_FUNDO),
	})
	return g
end

-- Arrasta "alvo" ao puxar "alca". Se foi só um toque, chama aoTocar.
local bloqueioArrasto = false -- true enquanto um slider está sendo usado

local function arrastar(alca, alvo, aoTocar)
	alca.Active = true
	local arrastando, inicio, posInicial, moveu = false, nil, nil, false

	alca.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			arrastando, moveu = true, false
			inicio = input.Position
			posInicial = alvo.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					arrastando = false
					if not moveu and aoTocar then aoTocar() end
				end
			end)
		end
	end)

	conectar(UserInputService.InputChanged, function(input)
		if arrastando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - inicio
			if d.Magnitude > 6 then moveu = true end
			if moveu and not bloqueioArrasto then
				alvo.Position = UDim2.new(
					posInicial.X.Scale, posInicial.X.Offset + d.X,
					posInicial.Y.Scale, posInicial.Y.Offset + d.Y
				)
			end
		end
	end)
end

------------------------------------------------------------
-- TELAS (menu + camada do ESP)
------------------------------------------------------------
local alvoGui = (gethui and gethui()) or playerGui

local gui = Instance.new("ScreenGui")
gui.Name = "VISION_HUB"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = alvoGui

-- Camada onde o ESP e o círculo do FOV são desenhados (fica atrás do menu)
local overlay = Instance.new("ScreenGui")
overlay.Name = "VISION_OVERLAY"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 0
overlay.Parent = alvoGui

------------------------------------------------------------
-- JANELA
------------------------------------------------------------
local W, H = 560, 340
local SB = 150  -- largura da barra lateral
local TOP = 38  -- altura da barra do topo

local raiz = Instance.new("Frame") -- é ela que se move ao arrastar
raiz.AnchorPoint = Vector2.new(0.5, 0.5)
raiz.Size = UDim2.fromOffset(W, H)
raiz.Position = UDim2.fromScale(0.5, 0.5)
raiz.BackgroundTransparency = 1
raiz.Visible = true
raiz.Parent = gui

local painel = Instance.new("Frame")
painel.AnchorPoint = Vector2.new(0.5, 0.5)
painel.Position = UDim2.fromScale(0.5, 0.5)
painel.Size = UDim2.fromScale(1, 1)
painel.BackgroundColor3 = Color3.new(1, 1, 1)
painel.BackgroundTransparency = 0.02
painel.BorderSizePixel = 0
painel.Parent = raiz
arredondar(painel, 14)
borda(painel, BORDA, 0.45)
degradeAzulPreto().Parent = painel
arrastar(painel, raiz)

-- Reduz a janela automaticamente em telas pequenas
local escala = Instance.new("UIScale")
escala.Parent = painel
local function ajustarEscala()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	escala.Scale = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 24) / H), 0.45, 1)
end
ajustarEscala()
task.spawn(function()
	while ativo do
		ajustarEscala()
		task.wait(1)
	end
end)

-- Título
local tituloTxt = texto(painel, "VISION HUB", 14, TEXTO, true)
tituloTxt.Position = UDim2.fromOffset(16, 0)
tituloTxt.Size = UDim2.fromOffset(SB - 32, TOP)

local function linhaH(x, y, w)
	local l = Instance.new("Frame")
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, 1)
	l.BackgroundColor3 = BORDA
	l.BackgroundTransparency = 0.7
	l.BorderSizePixel = 0
	l.Parent = painel
	return l
end

local linhaV = Instance.new("Frame")
linhaV.Position = UDim2.fromOffset(SB, 0)
linhaV.Size = UDim2.fromOffset(1, H)
linhaV.BackgroundColor3 = BORDA
linhaV.BackgroundTransparency = 0.7
linhaV.BorderSizePixel = 0
linhaV.Parent = painel

linhaH(0, TOP, SB)      -- alinhada com a linha da barra do topo
linhaH(0, H - 62, SB)   -- acima do perfil
linhaH(SB, TOP, W - SB) -- abaixo da barra do topo

------------------------------------------------------------
-- BARRA DO TOPO (nome da aba) + ÁREA DAS PÁGINAS
------------------------------------------------------------
local topbar = Instance.new("Frame")
topbar.Position = UDim2.fromOffset(SB + 1, 0)
topbar.Size = UDim2.fromOffset(W - SB - 1, TOP)
topbar.BackgroundTransparency = 1
topbar.Parent = painel
arrastar(topbar, raiz)

local tabTitulo = texto(topbar, "ESP", 12, TEXTO, true)
tabTitulo.Position = UDim2.fromOffset(16, 0)
tabTitulo.Size = UDim2.new(1, -32, 1, 0)

local nomes = { "ESP", "Aim", "Farm" }
local icones = { "\u{1F50D}", "\u{1F3AF}", "\u{1F69B}" } -- lupa, alvo, caminhão
local abas, paginas, pagY = {}, {}, {}

local function selecionar(i)
	for j, aba in ipairs(abas) do
		local on = (i == j)
		aba.frame.BackgroundTransparency = on and 0.82 or 1
		aba.icone.TextTransparency = on and 0 or 0.5
		aba.nome.TextColor3 = on and TEXTO or MUTE
		paginas[j].Visible = on
	end
	tabTitulo.Text = nomes[i]
end

for i = 1, #nomes do
	-- item da barra lateral
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(10, TOP + 12 + (i - 1) * 36)
	f.Size = UDim2.fromOffset(SB - 20, 32)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = painel
	arredondar(f, 8)

	local ic = texto(f, icones[i], 14, TEXTO, false, true)
	ic.Position = UDim2.fromOffset(6, 0)
	ic.Size = UDim2.fromOffset(22, 32)

	local nm = texto(f, nomes[i], 12, MUTE, true)
	nm.Position = UDim2.fromOffset(36, 0)
	nm.Size = UDim2.new(1, -40, 1, 0)

	abas[i] = { frame = f, icone = ic, nome = nm }

	-- toque troca a aba; arrastar o item move a janela
	arrastar(f, raiz, function() selecionar(i) end)

	-- página
	local pag = Instance.new("Frame")
	pag.Position = UDim2.fromOffset(SB + 1, TOP + 1)
	pag.Size = UDim2.fromOffset(W - SB - 1, H - TOP - 1)
	pag.BackgroundTransparency = 1
	pag.Visible = false
	pag.Parent = painel
	paginas[i] = pag
	pagY[i] = { 10, 10 } -- próxima posição Y de cada coluna
end

-- Perfil no rodapé da barra lateral
local avatar = Instance.new("ImageLabel")
avatar.Position = UDim2.fromOffset(14, H - 52)
avatar.Size = UDim2.fromOffset(32, 32)
avatar.BackgroundColor3 = TRILHO_OFF
avatar.BorderSizePixel = 0
avatar.Image = ""
avatar.Parent = painel
arredondar(avatar, 16)

local perfilNome = texto(painel, meuJogador.DisplayName, 11, TEXTO, true)
perfilNome.Position = UDim2.fromOffset(54, H - 52)
perfilNome.Size = UDim2.fromOffset(SB - 62, 16)
perfilNome.TextTruncate = Enum.TextTruncate.AtEnd

local perfilUser = texto(painel, "@" .. meuJogador.Name, 9, MUTE, false)
perfilUser.Position = UDim2.fromOffset(54, H - 36)
perfilUser.Size = UDim2.fromOffset(SB - 62, 14)
perfilUser.TextTruncate = Enum.TextTruncate.AtEnd

task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(
			meuJogador.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and img and ativo then avatar.Image = img end
end)

------------------------------------------------------------
-- CARDS E COMPONENTES (toggle e slider)
------------------------------------------------------------
local CW = 187   -- largura de cada card (2 colunas)
local LH = 34    -- altura da linha de toggle
local SH = 48    -- altura da linha de slider

local function novoCard(i, col)
	local x = 12 + (col - 1) * (CW + 12)
	local topo = pagY[i][col]

	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(x, topo)
	frame.Size = UDim2.fromOffset(CW, 8)
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 0.38
	frame.BorderSizePixel = 0
	frame.Parent = paginas[i]
	arredondar(frame, 10)
	borda(frame, BORDA, 0.55)

	local card = { frame = frame, h = 4 }
	function card.fechar()
		frame.Size = UDim2.fromOffset(CW, card.h + 4)
		pagY[i][col] = topo + card.h + 4 + 10
	end
	card.fechar()
	return card
end

local function criarToggle(card, nome, aoMudar)
	local linha = Instance.new("Frame")
	linha.Position = UDim2.fromOffset(0, card.h)
	linha.Size = UDim2.fromOffset(CW, LH)
	linha.BackgroundTransparency = 1
	linha.Parent = card.frame

	local l = texto(linha, nome, 12, TEXTO, false)
	l.Position = UDim2.fromOffset(12, 0)
	l.Size = UDim2.new(1, -66, 1, 0)
	l.TextTruncate = Enum.TextTruncate.AtEnd

	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.fromOffset(36, 20)
	trilho.Position = UDim2.new(1, -48, 0.5, -10)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = linha
	arredondar(trilho, 10)

	local bola = Instance.new("Frame")
	bola.Size = UDim2.fromOffset(14, 14)
	bola.Position = UDim2.new(0, 3, 0.5, -7)
	bola.BackgroundColor3 = MUTE
	bola.BorderSizePixel = 0
	bola.Parent = trilho
	arredondar(bola, 7)

	local clique = Instance.new("TextButton")
	clique.Size = UDim2.new(1, 0, 1, 0)
	clique.BackgroundTransparency = 1
	clique.Text = ""
	clique.Parent = linha

	local ligado = false
	clique.MouseButton1Click:Connect(function()
		ligado = not ligado
		local info = TweenInfo.new(0.15)
		TweenService:Create(trilho, info, {
			BackgroundColor3 = ligado and ACENTO or TRILHO_OFF
		}):Play()
		TweenService:Create(bola, info, {
			Position = ligado and UDim2.new(0, 19, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
			BackgroundColor3 = ligado and Color3.new(1, 1, 1) or MUTE
		}):Play()
		if aoMudar then aoMudar(ligado) end
	end)

	card.h = card.h + LH
	card.fechar()
end

local function criarSlider(card, nome, minimo, maximo, inicial, sufixo, aoMudar)
	local linha = Instance.new("Frame")
	linha.Position = UDim2.fromOffset(0, card.h)
	linha.Size = UDim2.fromOffset(CW, SH)
	linha.BackgroundTransparency = 1
	linha.Parent = card.frame

	local l = texto(linha, nome, 12, TEXTO, false)
	l.Position = UDim2.fromOffset(12, 6)
	l.Size = UDim2.new(1, -80, 0, 16)
	l.TextTruncate = Enum.TextTruncate.AtEnd

	local valor = texto(linha, "", 11, MUTE, false)
	valor.Position = UDim2.new(1, -62, 0, 6)
	valor.Size = UDim2.fromOffset(50, 16)
	valor.TextXAlignment = Enum.TextXAlignment.Right

	local area = Instance.new("Frame")
	area.Position = UDim2.fromOffset(12, 24)
	area.Size = UDim2.new(1, -24, 0, 22)
	area.BackgroundTransparency = 1
	area.Active = true
	area.Parent = linha

	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.new(1, 0, 0, 5)
	trilho.Position = UDim2.new(0, 0, 0.5, -2)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = area
	arredondar(trilho, 3)

	local preench = Instance.new("Frame")
	preench.BackgroundColor3 = ACENTO
	preench.BorderSizePixel = 0
	preench.Size = UDim2.new(0, 0, 1, 0)
	preench.Parent = trilho
	arredondar(preench, 3)

	local bola = Instance.new("Frame")
	bola.Size = UDim2.fromOffset(12, 12)
	bola.AnchorPoint = Vector2.new(0.5, 0.5)
	bola.BackgroundColor3 = Color3.new(1, 1, 1)
	bola.BorderSizePixel = 0
	bola.Parent = trilho
	arredondar(bola, 6)

	local function definir(v)
		v = math.clamp(math.floor(v + 0.5), minimo, maximo)
		local rel = (v - minimo) / (maximo - minimo)
		preench.Size = UDim2.new(rel, 0, 1, 0)
		bola.Position = UDim2.new(rel, 0, 0.5, 0)
		valor.Text = v .. sufixo
		if aoMudar then aoMudar(v) end
	end
	definir(inicial)

	local usando = false
	local function pelaPosicao(x)
		local rel = math.clamp((x - trilho.AbsolutePosition.X) / trilho.AbsoluteSize.X, 0, 1)
		definir(minimo + rel * (maximo - minimo))
	end

	area.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			usando = true
			bloqueioArrasto = true
			pelaPosicao(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					usando = false
					bloqueioArrasto = false
				end
			end)
		end
	end)

	conectar(UserInputService.InputChanged, function(input)
		if usando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			pelaPosicao(input.Position.X)
		end
	end)

	card.h = card.h + SH
	card.fechar()
end

-- Linha de status (texto pequeno dentro do card)
local function criarStatus(card, inicial)
	local linha = Instance.new("Frame")
	linha.Position = UDim2.fromOffset(0, card.h)
	linha.Size = UDim2.fromOffset(CW, 32)
	linha.BackgroundTransparency = 1
	linha.Parent = card.frame

	local l = texto(linha, inicial, 10, MUTE, false)
	l.Position = UDim2.fromOffset(12, 0)
	l.Size = UDim2.new(1, -24, 1, 0)
	l.TextWrapped = true
	l.TextYAlignment = Enum.TextYAlignment.Top

	card.h = card.h + 32
	card.fechar()
	return function(t)
		if l.Text ~= t then l.Text = t end
	end
end


------------------------------------------------------------
-- ESTADO DO ESP / AIM
------------------------------------------------------------
local espEsqueleto, espLinha = false, false
local aimAtivo = false
local fovRaio = 120   -- pixels
local aimForca = 30   -- 1 a 100 (quanto maior, mais gruda)

-- FARM
local lixeiroAtivo, lixosPorEntrega = false, 10
local roubaAtivo = false
local setStatusLixo = function() end
local setStatusRouba = function() end

------------------------------------------------------------
-- OPÇÕES DAS ABAS
------------------------------------------------------------
-- ESP
do
	local c1 = novoCard(1, 1)
	criarToggle(c1, "ESP Esqueleto", function(v) espEsqueleto = v end)
	criarToggle(c1, "ESP Linha", function(v) espLinha = v end)
end

-- AIM
do
	local c1 = novoCard(2, 1)
	criarToggle(c1, "Aim FOV", function(v) aimAtivo = v end)
	criarSlider(c1, "Tamanho FOV", 40, 300, fovRaio, "", function(v) fovRaio = v end)

	local c2 = novoCard(2, 2)
	criarSlider(c2, "Força", 1, 100, aimForca, "%", function(v) aimForca = v end)
end

-- FARM
do
	local c1 = novoCard(3, 1)
	criarToggle(c1, "Auto Lixeiro", function(v)
		lixeiroAtivo = v
		if not v then setStatusLixo("Parado") end
	end)
	criarSlider(c1, "Lixos por entrega", 1, 10, lixosPorEntrega, "", function(v) lixosPorEntrega = v end)
	setStatusLixo = criarStatus(c1, "Parado")

	local c2 = novoCard(3, 2)
	criarToggle(c2, "Auto Rouba", function(v)
		roubaAtivo = v
		setStatusRouba(v and "Aguardando assalto..." or "Desligado")
	end)
	setStatusRouba = criarStatus(c2, "Desligado")
end

selecionar(1)

------------------------------------------------------------
-- DESENHO 2D (ESP) E CÍRCULO DO FOV
------------------------------------------------------------
local OSSOS_R15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local OSSOS_R6 = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function novaLinha(pai, cor)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = cor
	f.BorderSizePixel = 0
	f.Visible = false
	f.Parent = pai
	return f
end

local function ligar(f, a, b, espessura)
	local d = b - a
	f.Size = UDim2.fromOffset(d.Magnitude, espessura)
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Rotation = math.deg(math.atan2(d.Y, d.X))
	f.Visible = true
end

-- Círculo do FOV (azul marinho)
local fovCirculo = Instance.new("Frame")
fovCirculo.AnchorPoint = Vector2.new(0.5, 0.5)
fovCirculo.BackgroundTransparency = 1
fovCirculo.BorderSizePixel = 0
fovCirculo.Visible = false
fovCirculo.Parent = overlay
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = fovCirculo
	local s = Instance.new("UIStroke")
	s.Color = MARINHO
	s.Thickness = 1.5
	s.Parent = fovCirculo
end

local objetos = {}

local function criarObjetos(plr)
	if plr == meuJogador or objetos[plr] or not ativo then return end
	local pasta = Instance.new("Folder")
	pasta.Name = plr.Name
	pasta.Parent = overlay

	local o = { pasta = pasta, ossos = {} }
	for i = 1, 14 do
		o.ossos[i] = novaLinha(pasta, MARINHO) -- esqueleto azul marinho
	end
	o.tracer = novaLinha(pasta, MARINHO)

	objetos[plr] = o
end

local function removerObjetos(plr)
	local o = objetos[plr]
	if o then
		o.pasta:Destroy()
		objetos[plr] = nil
	end
end

local function ocultar(o)
	for _, f in ipairs(o.ossos) do f.Visible = false end
	o.tracer.Visible = false
end

for _, plr in ipairs(Players:GetPlayers()) do criarObjetos(plr) end
conectar(Players.PlayerAdded, criarObjetos)
conectar(Players.PlayerRemoving, removerObjetos)

local function atualizarJogador(cam, vp, plr, o)
	ocultar(o)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not (hum and root and head) or hum.Health <= 0 then return end

	-- Esqueleto
	if espEsqueleto then
		local ossos = hum.RigType == Enum.HumanoidRigType.R15 and OSSOS_R15 or OSSOS_R6
		for i, par in ipairs(ossos) do
			local pa, pb = char:FindFirstChild(par[1]), char:FindFirstChild(par[2])
			if pa and pb then
				local va = cam:WorldToViewportPoint(pa.Position)
				local vb = cam:WorldToViewportPoint(pb.Position)
				if va.Z > 0 and vb.Z > 0 then
					ligar(o.ossos[i], Vector2.new(va.X, va.Y), Vector2.new(vb.X, vb.Y), 1.5)
				end
			end
		end
	end

	-- Linha
	if espLinha then
		local base = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
		if base.Z > 0 then
			ligar(o.tracer, Vector2.new(vp.X / 2, vp.Y), Vector2.new(base.X, base.Y), 1)
		end
	end
end

------------------------------------------------------------
-- LOOP PRINCIPAL (aim + ESP), roda depois da câmera
------------------------------------------------------------
local desenhando = false

pcall(function() RunService:UnbindFromRenderStep("VISION_LOOP") end)
RunService:BindToRenderStep("VISION_LOOP", Enum.RenderPriority.Camera.Value + 1, function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local centro = Vector2.new(vp.X / 2, vp.Y / 2)

	-- AIM: gruda de leve em quem estiver dentro do FOV
	fovCirculo.Visible = aimAtivo
	if aimAtivo then
		fovCirculo.Size = UDim2.fromOffset(fovRaio * 2, fovRaio * 2)
		fovCirculo.Position = UDim2.fromOffset(centro.X, centro.Y)

		local alvoPos, melhor = nil, fovRaio
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= meuJogador and plr.Character then
				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
				local head = plr.Character:FindFirstChild("Head")
				if hum and head and hum.Health > 0 then
					local p = cam:WorldToViewportPoint(head.Position)
					if p.Z > 0 then
						local dist = (Vector2.new(p.X, p.Y) - centro).Magnitude
						if dist <= melhor then
							melhor = dist
							alvoPos = head.Position
						end
					end
				end
			end
		end

		if alvoPos then
			local alpha = (aimForca / 100) * 0.3
			cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, alvoPos), alpha)
		end
	end

	-- ESP
	if espEsqueleto or espLinha then
		desenhando = true
		for plr, o in pairs(objetos) do
			atualizarJogador(cam, vp, plr, o)
		end
	elseif desenhando then
		desenhando = false
		for _, o in pairs(objetos) do ocultar(o) end
	end
end)

------------------------------------------------------------
-- AUTO LIXEIRO: pega o saco de lixo, anda até a caçamba e entrega
------------------------------------------------------------
local TEMPO_COLETA = 2.5   -- espera depois de pegar um saco (barra "Collecting trash...")
local TEMPO_ENTREGA = 2.5  -- espera depois de entregar ("Delivering trash...")

local PAL_ENTREGA = { "deliver", "entreg", "dumpster", "cacamba", "caçamba", "lixeira", "descart" }
local PAL_LIXO = { "trash", "lixo", "garbage", "saco", "bag" }

local function contem(txt, lista)
	for _, p in ipairs(lista) do
		if txt:find(p, 1, true) then return true end
	end
	return false
end

local function ehPersonagem(inst)
	local m = inst:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end

local function posDe(p)
	local par = p.Parent
	if not par then return nil end
	if par:IsA("BasePart") then return par.Position end
	if par:IsA("Attachment") then return par.WorldPosition end
	if par:IsA("Model") then return par:GetPivot().Position end
	local bp = par:FindFirstAncestorWhichIsA("BasePart")
	return bp and bp.Position
end

local function textoPrompt(p)
	local t = (p.Name .. " " .. p.ActionText .. " " .. p.ObjectText):lower()
	local a = p.Parent
	for _ = 1, 3 do
		if a and a ~= workspace then
			t = t .. " " .. a.Name:lower()
			a = a.Parent
		end
	end
	return t
end

local function varrerPrompts()
	local sacos, entregas = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not ehPersonagem(d) then
			local t = textoPrompt(d)
			if contem(t, PAL_ENTREGA) then
				table.insert(entregas, { prompt = d })
			elseif contem(t, PAL_LIXO) then
				table.insert(sacos, { prompt = d })
			end
		end
	end
	return sacos, entregas
end

local function maisPerto(lista, root, usados)
	local melhor, dist = nil, math.huge
	for _, it in ipairs(lista) do
		local p = it.prompt
		if p.Parent and p.Enabled and not (usados[p] and tick() - usados[p] < 8) then
			local pos = posDe(p)
			if pos then
				local d = (pos - root.Position).Magnitude
				if d < dist then melhor, dist = it, d end
			end
		end
	end
	return melhor, dist
end

local function acionar(p)
	local hold = p.HoldDuration
	pcall(function() p.HoldDuration = 0 end)
	if fireproximityprompt then pcall(fireproximityprompt, p) end
	pcall(function() p.HoldDuration = hold end)
end

task.spawn(function()
	local sacos, entregas, ultimaBusca = {}, {}, 0
	local usados, carregados = {}, 0
	local ultPos, ultT = nil, tick()
	while ativo do
		task.wait(0.3)
		if lixeiroAtivo then
			local char = meuJogador.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				if tick() - ultimaBusca > 3 then
					sacos, entregas = varrerPrompts()
					ultimaBusca = tick()
				end

				local entregar = carregados >= lixosPorEntrega
				local alvo, dist
				if not entregar then
					alvo, dist = maisPerto(sacos, root, usados)
				end
				if not alvo and carregados > 0 then
					entregar = true
					alvo, dist = maisPerto(entregas, root, {})
				end

				if not alvo then
					setStatusLixo("Procurando " .. (entregar and "a caçamba" or "lixo") .. "...")
				else
					local pos = posDe(alvo.prompt)
					local alcance = math.max(3, math.min(alvo.prompt.MaxActivationDistance - 2, 8))
					if pos and dist > alcance then
						setStatusLixo((entregar and "Indo entregar" or "Indo pegar lixo") .. " (" .. carregados .. "/" .. lixosPorEntrega .. ")")
						hum:MoveTo(pos)
						-- se ficar preso por 3s, dá um pulo até o alvo
						if not ultPos or (root.Position - ultPos).Magnitude > 1.5 then
							ultPos, ultT = root.Position, tick()
						elseif tick() - ultT > 3 then
							root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
							ultPos, ultT = nil, tick()
						end
					else
						ultPos = nil
						acionar(alvo.prompt)
						if entregar then
							setStatusLixo("Entregando lixo...")
							carregados, usados = 0, {}
							task.wait(TEMPO_ENTREGA)
						else
							carregados = carregados + 1
							usados[alvo.prompt] = tick()
							setStatusLixo("Coletando (" .. carregados .. "/" .. lixosPorEntrega .. ")")
							task.wait(TEMPO_COLETA)
						end
					end
				end
			end
		end
	end
end)

------------------------------------------------------------
-- AUTO ROUBA: detecta o mini-game do assalto (círculo + tecla T + "ERROS 0/3")
-- e aperta T quando o marcador vermelho passa pela parte verde
------------------------------------------------------------
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function apertarT(escopo)
	task.spawn(function()
		local feito = false
		if VIM then
			feito = pcall(function()
				VIM:SendKeyEvent(true, Enum.KeyCode.T, false, game)
				task.wait(0.03)
				VIM:SendKeyEvent(false, Enum.KeyCode.T, false, game)
			end)
		end
		if not feito and keypress then
			feito = pcall(function()
				keypress(0x54)
				task.wait(0.03)
				keyrelease(0x54)
			end)
		end
		if not feito and escopo and firesignal then
			for _, b in ipairs(escopo:GetDescendants()) do
				if b:IsA("TextButton") or b:IsA("ImageButton") then
					pcall(firesignal, b.MouseButton1Click)
					pcall(firesignal, b.Activated)
				end
			end
		end
	end)
end

local function ehMeu(o) return o:IsDescendantOf(gui) or o:IsDescendantOf(overlay) end

local function guiVisivel(o)
	local x = o
	while x do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("ScreenGui") and not x.Enabled then return false end
		x = x.Parent
	end
	return true
end

-- Acha o texto "ERROS x/3" e devolve (label, raiz do mini-game)
local function acharAssalto()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and not ehMeu(d) then
			local t = d.Text:upper()
			if (t:find("ERROS", 1, true) or t:find("ERRORS", 1, true)) and guiVisivel(d) then
				local r = d
				while r.Parent and r.Parent:IsA("GuiObject") and #r.Parent:GetDescendants() <= 80 do
					r = r.Parent
				end
				if r.Parent and r.Parent:IsA("ScreenGui") and #r.Parent:GetDescendants() <= 80 then
					r = r.Parent
				end
				return d, r
			end
		end
	end
	return nil
end

local function classeCor(c)
	if c.R > 0.65 and c.G < 0.4 and c.B < 0.4 then return "vermelho" end
	if c.G > 0.55 and c.G > c.R + 0.15 and c.G > c.B - 0.05 and c.R < 0.6 then return "verde" end
	return nil
end

-- Separa os elementos vermelhos (marcador) e verdes (zona certa) do mini-game
local function coletarCores(escopo)
	local verm, verd = {}, {}
	local function add(el, c)
		local k = classeCor(c)
		if k and el and el:IsA("GuiObject") and guiVisivel(el) then
			table.insert(k == "vermelho" and verm or verd, el)
		end
	end
	for _, o in ipairs(escopo:GetDescendants()) do
		if o:IsA("Frame") then
			if o.BackgroundTransparency < 0.9 then add(o, o.BackgroundColor3) end
		elseif o:IsA("ImageLabel") then
			if o.ImageTransparency < 0.9 then add(o, o.ImageColor3) end
		elseif o:IsA("UIStroke") then
			add(o.Parent, o.Color)
		elseif o:IsA("UIGradient") then
			add(o.Parent, o.Color.Keypoints[1].Value)
		end
	end
	return verm, verd
end

-- Centro do círculo = maior elemento quadrado dentro do mini-game
local function centroDoCirculo(escopo)
	local melhor, tam = nil, 0
	for _, o in ipairs(escopo:GetDescendants()) do
		if o:IsA("GuiObject") and guiVisivel(o) then
			local s = o.AbsoluteSize
			if math.abs(s.X - s.Y) < 4 and s.X > tam then melhor, tam = o, s.X end
		end
	end
	if melhor then return melhor.AbsolutePosition + melhor.AbsoluteSize / 2 end
	return nil
end

local function anguloDe(el, centro)
	local d = (el.AbsolutePosition + el.AbsoluteSize / 2) - centro
	if d.Magnitude > 6 then return math.atan2(d.Y, d.X) end
	return math.rad(el.AbsoluteRotation - 90)
end

local function difAngulo(a, b)
	local d = (a - b) % (math.pi * 2)
	if d > math.pi then d = math.pi * 2 - d end
	return d
end

local TOLERANCIA = 0.2 -- radianos (~11 graus)

do
	local label, raiz = nil, nil
	local verm, verd, centro = {}, {}, nil
	local ultBusca, ultCores, ultT, inicioAssalto = 0, 0, 0, 0
	local avisou = false

	conectar(RunService.Heartbeat, function()
		if not roubaAtivo then
			label = nil
			return
		end
		local agora = tick()

		-- procura o mini-game enquanto não estiver em um assalto
		if not label then
			if agora - ultBusca > 0.5 then
				ultBusca = agora
				label, raiz = acharAssalto()
				if label then
					inicioAssalto, avisou, ultCores = agora, false, 0
					setStatusRouba("Assalto detectado!")
				end
			end
			return
		end

		-- o mini-game fechou
		if not label.Parent or not guiVisivel(label) then
			label = nil
			setStatusRouba("Aguardando assalto...")
			return
		end

		-- atualiza a lista de elementos algumas vezes por segundo
		if agora - ultCores > 0.4 then
			ultCores = agora
			verm, verd = coletarCores(raiz)
			centro = centroDoCirculo(raiz)
			if (#verm == 0 or #verd == 0) and not avisou and agora - inicioAssalto > 2 then
				avisou = true
				warn("[VISION] Auto Rouba: nao achei marcador/zona verde. Elementos do mini-game:")
				for _, o in ipairs(raiz:GetDescendants()) do
					warn("[VISION]", o.ClassName, o:GetFullName())
				end
			end
		end

		if not centro or #verm == 0 or #verd == 0 then
			setStatusRouba("Assalto: lendo o mini-game...")
			return
		end

		-- marcador vermelho dentro da zona verde -> aperta T
		local marc = verm[1]
		if marc.Parent then
			local am = anguloDe(marc, centro)
			for _, v in ipairs(verd) do
				if v.Parent and difAngulo(am, anguloDe(v, centro)) < TOLERANCIA and agora - ultT > 0.35 then
					ultT = agora
					apertarT(raiz)
					setStatusRouba("Assalto: acertando T")
					break
				end
			end
		end
	end)
end


------------------------------------------------------------
-- BOTÃO ABRIR/FECHAR (combina com o menu, arrastável)
------------------------------------------------------------
local botao = Instance.new("Frame")
botao.Size = UDim2.fromOffset(46, 46)
botao.Position = UDim2.new(0, 16, 0.5, -23)
botao.BackgroundColor3 = Color3.new(1, 1, 1)
botao.BorderSizePixel = 0
botao.Parent = gui
arredondar(botao, 14)
degradeAzulPreto().Parent = botao

local bordaBotao = borda(botao, ACENTO, 0.15, 2)

local textoBotao = texto(botao, "7V", 16, TEXTO, true, true)

arrastar(botao, botao, function()
	raiz.Visible = not raiz.Visible
	-- pequeno feedback: a borda "pisca" ao tocar
	bordaBotao.Transparency = 0.6
	TweenService:Create(bordaBotao, TweenInfo.new(0.25), { Transparency = 0.15 }):Play()
end)

------------------------------------------------------------
-- DESCARREGAR (bolinha vermelha da janela)
------------------------------------------------------------
descarregar = function()
	ativo = false
	pcall(function() RunService:UnbindFromRenderStep("VISION_LOOP") end)
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	conexoes = {}
	pcall(function() gui:Destroy() end)
	pcall(function() overlay:Destroy() end)
	if env.SEVEN_DESCARREGAR == descarregar then env.SEVEN_DESCARREGAR = nil end
end
env.SEVEN_DESCARREGAR = descarregar
