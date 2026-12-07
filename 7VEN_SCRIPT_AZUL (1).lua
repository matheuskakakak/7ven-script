-- 7VEN SCRIPT | ESP + Aim (menu azul e preto)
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
gui.Name = "7VEN_SCRIPT"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = alvoGui

-- Camada onde o ESP e o círculo do FOV são desenhados (fica atrás do menu)
local overlay = Instance.new("ScreenGui")
overlay.Name = "7VEN_OVERLAY"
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

-- Bolinhas do topo: vermelha = fechar, amarela = esconder, verde = centralizar
local function bolinha(x, cor, aoClicar)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(22, 22)
	b.Position = UDim2.fromOffset(x - 5, 9)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AutoButtonColor = false
	b.Parent = painel
	local d = Instance.new("Frame")
	d.Size = UDim2.fromOffset(12, 12)
	d.Position = UDim2.new(0.5, -6, 0.5, -6)
	d.BackgroundColor3 = cor
	d.BorderSizePixel = 0
	d.Parent = b
	arredondar(d, 6)
	b.MouseButton1Click:Connect(aoClicar)
end

bolinha(14, Color3.fromRGB(255, 95, 86), function() if descarregar then descarregar() end end)
bolinha(32, Color3.fromRGB(255, 189, 46), function() raiz.Visible = false end)
bolinha(50, Color3.fromRGB(39, 201, 63), function() raiz.Position = UDim2.fromScale(0.5, 0.5) end)

-- Título
local tituloTxt = texto(painel, "7VEN SCRIPT", 13, TEXTO, true)
tituloTxt.Position = UDim2.fromOffset(16, 38)
tituloTxt.Size = UDim2.fromOffset(SB - 60, 16)

local subTxt = texto(painel, "ESP + Aim | by kikobots", 9, MUTE, false)
subTxt.Position = UDim2.fromOffset(16, 55)
subTxt.Size = UDim2.fromOffset(SB - 36, 12)
subTxt.TextTruncate = Enum.TextTruncate.AtEnd

-- Globo: copia o link do Discord
local globo = Instance.new("TextButton")
globo.Size = UDim2.fromOffset(26, 26)
globo.Position = UDim2.fromOffset(SB - 36, 38)
globo.BackgroundTransparency = 1
globo.Text = "\u{1F310}"
globo.TextSize = 16
globo.Font = Enum.Font.Gotham
globo.TextColor3 = TEXTO
globo.TextTransparency = 0.25
globo.Parent = painel
globo.MouseButton1Click:Connect(function()
	local copiar = setclipboard or toclipboard
	if copiar then pcall(copiar, DISCORD) end
	globo.Text = "\u{2713}"
	task.delay(1.5, function()
		if ativo then globo.Text = "\u{1F310}" end
	end)
end)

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

linhaH(0, 76, SB)       -- abaixo do título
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

local nomes = { "ESP", "Aim" }
local icones = { "\u{1F441}\u{FE0F}", "\u{1F3AF}" } -- olho, alvo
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
	f.Position = UDim2.fromOffset(10, 86 + (i - 1) * 36)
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

------------------------------------------------------------
-- ESTADO DO ESP / AIM
------------------------------------------------------------
local espEsqueleto, espCaixa, espLinha = false, false, false
local aimAtivo = false
local fovRaio = 120   -- pixels
local aimForca = 30   -- 1 a 100 (quanto maior, mais gruda)

------------------------------------------------------------
-- OPÇÕES DAS ABAS
------------------------------------------------------------
-- ESP
do
	local c1 = novoCard(1, 1)
	criarToggle(c1, "ESP Esqueleto", function(v) espEsqueleto = v end)
	criarToggle(c1, "ESP Caixa + Vida", function(v) espCaixa = v end)

	local c2 = novoCard(1, 2)
	criarToggle(c2, "ESP Linha", function(v) espLinha = v end)
end

-- AIM
do
	local c1 = novoCard(2, 1)
	criarToggle(c1, "Aim FOV", function(v) aimAtivo = v end)
	criarSlider(c1, "Tamanho FOV", 40, 300, fovRaio, "", function(v) fovRaio = v end)

	local c2 = novoCard(2, 2)
	criarSlider(c2, "Força", 1, 100, aimForca, "%", function(v) aimForca = v end)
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

	local caixa = Instance.new("Frame")
	caixa.BackgroundTransparency = 1
	caixa.BorderSizePixel = 0
	caixa.Visible = false
	caixa.Parent = pasta
	local st = Instance.new("UIStroke")
	st.Color = MARINHO
	st.Thickness = 1.5
	st.Parent = caixa
	o.caixa = caixa

	local bg = Instance.new("Frame")
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BackgroundTransparency = 0.4
	bg.BorderSizePixel = 0
	bg.Visible = false
	bg.Parent = pasta
	o.vidaBg = bg

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = MARINHO -- barra de vida azul marinho
	fill.BorderSizePixel = 0
	fill.Visible = false
	fill.Parent = pasta
	o.vidaFill = fill

	local vt = Instance.new("TextLabel")
	vt.BackgroundTransparency = 1
	vt.Size = UDim2.fromOffset(60, 12)
	vt.TextSize = 11
	vt.Font = Enum.Font.GothamBold
	vt.TextColor3 = MARINHO
	vt.TextStrokeColor3 = Color3.new(1, 1, 1) -- contorno branco pra dar pra ler
	vt.TextStrokeTransparency = 0.3
	vt.Visible = false
	vt.Parent = pasta
	o.vidaTxt = vt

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
	o.caixa.Visible = false
	o.vidaBg.Visible = false
	o.vidaFill.Visible = false
	o.vidaTxt.Visible = false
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

	-- Caixa + vida e linha
	if espCaixa or espLinha then
		local topo = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
		local base = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
		if topo.Z > 0 and base.Z > 0 then
			local alt = base.Y - topo.Y
			local larg = alt * 0.55
			local cx = (topo.X + base.X) / 2

			if espCaixa and alt > 2 then
				o.caixa.Position = UDim2.fromOffset(cx - larg / 2, topo.Y)
				o.caixa.Size = UDim2.fromOffset(larg, alt)
				o.caixa.Visible = true

				local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				local bx = cx - larg / 2 - 6
				o.vidaBg.Position = UDim2.fromOffset(bx, topo.Y)
				o.vidaBg.Size = UDim2.fromOffset(3, alt)
				o.vidaBg.Visible = true
				o.vidaFill.Position = UDim2.fromOffset(bx, topo.Y + alt * (1 - pct))
				o.vidaFill.Size = UDim2.fromOffset(3, alt * pct)
				o.vidaFill.Visible = true

				o.vidaTxt.Text = tostring(math.floor(hum.Health))
				o.vidaTxt.Position = UDim2.fromOffset(cx - 30, topo.Y - 14)
				o.vidaTxt.Visible = true
			end

			if espLinha then
				ligar(o.tracer, Vector2.new(vp.X / 2, vp.Y), Vector2.new(cx, base.Y), 1)
			end
		end
	end
end

------------------------------------------------------------
-- LOOP PRINCIPAL (aim + ESP), roda depois da câmera
------------------------------------------------------------
local desenhando = false

pcall(function() RunService:UnbindFromRenderStep("7VEN_LOOP") end)
RunService:BindToRenderStep("7VEN_LOOP", Enum.RenderPriority.Camera.Value + 1, function()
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
	if espEsqueleto or espCaixa or espLinha then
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
	pcall(function() RunService:UnbindFromRenderStep("7VEN_LOOP") end)
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	conexoes = {}
	pcall(function() gui:Destroy() end)
	pcall(function() overlay:Destroy() end)
	if env.SEVEN_DESCARREGAR == descarregar then env.SEVEN_DESCARREGAR = nil end
end
env.SEVEN_DESCARREGAR = descarregar
