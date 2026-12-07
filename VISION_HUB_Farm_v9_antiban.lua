-- VISION HUB | ESP + Aim + Auto Lixeiro + Rouba + Revista + Locais (menu azul e preto)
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

local nomes = { "ESP", "Aim", "Farm", "Locais" }
local icones = { "\u{25C6}", "\u{271A}", "\u{2605}", "\u{25CF}" } -- losango, cruz, estrela, bolinha, triângulo (monocromáticos)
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
	local pag = Instance.new("ScrollingFrame")
	pag.Position = UDim2.fromOffset(SB + 1, TOP + 1)
	pag.Size = UDim2.fromOffset(W - SB - 1, H - TOP - 1)
	pag.BackgroundTransparency = 1
	pag.BorderSizePixel = 0
	pag.ScrollBarThickness = 3
	pag.ScrollBarImageColor3 = BORDA
	pag.CanvasSize = UDim2.new()
	pag.AutomaticCanvasSize = Enum.AutomaticSize.Y
	pag.ScrollingDirection = Enum.ScrollingDirection.Y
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
	local function mudar(novo)
		if novo == ligado then return end
		ligado = novo
		local info = TweenInfo.new(0.15)
		TweenService:Create(trilho, info, {
			BackgroundColor3 = ligado and ACENTO or TRILHO_OFF
		}):Play()
		TweenService:Create(bola, info, {
			Position = ligado and UDim2.new(0, 19, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
			BackgroundColor3 = ligado and Color3.new(1, 1, 1) or MUTE
		}):Play()
		if aoMudar then aoMudar(ligado) end
	end
	clique.MouseButton1Click:Connect(function() mudar(not ligado) end)

	card.h = card.h + LH
	card.fechar()
	return mudar -- permite ligar/desligar por código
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
			card.frame.Parent.ScrollingEnabled = false
			pelaPosicao(input.Position.X)
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					usando = false
					bloqueioArrasto = false
					card.frame.Parent.ScrollingEnabled = true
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
-- ESTADO / PALETA
------------------------------------------------------------
local PALETA = {
	{ "Azul marinho", Color3.fromRGB(10, 36, 135) },
	{ "Azul", Color3.fromRGB(48, 118, 255) },
	{ "Ciano", Color3.fromRGB(0, 220, 255) },
	{ "Verde", Color3.fromRGB(40, 220, 90) },
	{ "Amarelo", Color3.fromRGB(255, 220, 40) },
	{ "Laranja", Color3.fromRGB(255, 140, 30) },
	{ "Vermelho", Color3.fromRGB(235, 40, 50) },
	{ "Rosa", Color3.fromRGB(255, 90, 200) },
	{ "Roxo", Color3.fromRGB(150, 80, 255) },
	{ "Branco", Color3.fromRGB(255, 255, 255) },
}

-- ESP
local espEsqueleto, espLinha, espCaixa, espNome, espVida = false, false, false, false, false
local corEsqueleto, corLinha, corCaixa, corNome = PALETA[1][2], PALETA[1][2], PALETA[1][2], PALETA[10][2]
local espGrossura, espDistMax = 2, 1500

-- AIM
local aimAtivo = false
local fovRaio, aimForca = 120, 30
local fovCor = PALETA[1][2]
local miraAtiva, miraForma, miraTam, miraCor = false, "CRUZ", 24, PALETA[2][2]

-- FARM
local lixeiroAtivo, lixosPorEntrega = false, 10
-- estado do Auto Lixeiro (sacola, estatísticas da sessão)
local LIXO = { carregados = 0, coletados = 0, entregas = 0, inicio = 0, antiAfk = false, reserva = false,
	setSessao = function() end, listar = function() end }
local mapaRegistrar = function() end -- o mapa preenche isso (guarda lixo/caçamba vistos)
local roubaAtivo = false
local farmGeracao = 0 -- sobe quando o farm liga/desliga e cancela qualquer caminhada em andamento
local pararMovimento = function() end

-- TELEPORTE
local itensEsp = false
local catIdx = 1
local scanLocais = function() return {} end
local itensScan = 0
local acaoParar = function() end
local autoJobAtivo, jobIdx, jobScan = false, 1, 0
local setStatusJob = function() end
local acaoListar = function() end
local acaoTpCarro, acaoTpLocal, acaoVoltar, acaoSalvar, acaoIrSalvo =
	function() end, function() end, function() end, function() end, function() end
-- ligação do farm com a aba Mapa (definidas lá embaixo)
local mapaDestinoAuto = function() end
local revistarAtivo, aceitarAtivo, revistaDist = false, false, 12
local setStatusRevista = function() end
local mapaLembrado = function() return nil end
local setStatusLixo, setStatusRouba, setStatusLocal, setTextoCarro =
	function() end, function() end, function() end, function() end

------------------------------------------------------------
-- COMPONENTES NOVOS: seletor (toque troca a opção) e botão
------------------------------------------------------------
local function criarSeletor(card, nome, opcoes, idx, aoMudar, comCor)
	local linha = Instance.new("Frame")
	linha.Position = UDim2.fromOffset(0, card.h)
	linha.Size = UDim2.fromOffset(CW, LH)
	linha.BackgroundTransparency = 1
	linha.Parent = card.frame

	local l = texto(linha, nome, 12, TEXTO, false)
	l.Position = UDim2.fromOffset(12, 0)
	l.Size = UDim2.new(1, -112, 1, 0)
	l.TextTruncate = Enum.TextTruncate.AtEnd

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(92, 22)
	btn.Position = UDim2.new(1, -100, 0.5, -11)
	btn.BackgroundColor3 = TRILHO_OFF
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = linha
	arredondar(btn, 6)

	local amostra
	if comCor then
		amostra = Instance.new("Frame")
		amostra.Size = UDim2.fromOffset(12, 12)
		amostra.Position = UDim2.fromOffset(6, 5)
		amostra.BorderSizePixel = 0
		amostra.Parent = btn
		arredondar(amostra, 6)
	end

	local t = texto(btn, "", 10, TEXTO, false, true)
	if comCor then
		t.Position = UDim2.fromOffset(22, 0)
		t.Size = UDim2.new(1, -24, 1, 0)
	end
	t.TextTruncate = Enum.TextTruncate.AtEnd

	local function atualizar()
		local o = opcoes[idx]
		t.Text = o[1]
		if amostra then amostra.BackgroundColor3 = o[2] end
		if aoMudar then aoMudar(o[2], o[1], idx) end
	end
	btn.MouseButton1Click:Connect(function()
		idx = idx % #opcoes + 1
		atualizar()
	end)
	atualizar()

	card.h = card.h + LH
	card.fechar()
end

local function criarBotao(card, nome, fn)
	local linha = Instance.new("Frame")
	linha.Position = UDim2.fromOffset(0, card.h)
	linha.Size = UDim2.fromOffset(CW, LH)
	linha.BackgroundTransparency = 1
	linha.Parent = card.frame

	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(12, 4)
	b.Size = UDim2.fromOffset(CW - 24, LH - 8)
	b.BackgroundColor3 = ACENTO
	b.BackgroundTransparency = 0.35
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = nome
	b.TextSize = 11
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = TEXTO
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Parent = linha
	arredondar(b, 7)
	b.MouseButton1Click:Connect(function() fn() end)

	card.h = card.h + LH
	card.fechar()
	return function(t) b.Text = t end
end

------------------------------------------------------------
-- CÍRCULO DO FOV + MIRA CUSTOMIZADA (ficam na camada atrás do menu)
------------------------------------------------------------
local fovCirculo = Instance.new("Frame")
fovCirculo.AnchorPoint = Vector2.new(0.5, 0.5)
fovCirculo.BackgroundTransparency = 1
fovCirculo.BorderSizePixel = 0
fovCirculo.Visible = false
fovCirculo.Parent = overlay
local fovStroke
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = fovCirculo
	fovStroke = Instance.new("UIStroke")
	fovStroke.Color = fovCor
	fovStroke.Thickness = 1.5
	fovStroke.Parent = fovCirculo
end

local mira = Instance.new("Frame")
mira.AnchorPoint = Vector2.new(0.5, 0.5)
mira.BackgroundTransparency = 1
mira.BorderSizePixel = 0
mira.Visible = false
mira.Parent = overlay

local miraH = Instance.new("Frame")
miraH.AnchorPoint = Vector2.new(0.5, 0.5)
miraH.Position = UDim2.fromScale(0.5, 0.5)
miraH.Size = UDim2.new(1, 0, 0, 2)
miraH.BorderSizePixel = 0
miraH.Parent = mira

local miraV = Instance.new("Frame")
miraV.AnchorPoint = Vector2.new(0.5, 0.5)
miraV.Position = UDim2.fromScale(0.5, 0.5)
miraV.Size = UDim2.new(0, 2, 1, 0)
miraV.BorderSizePixel = 0
miraV.Parent = mira

local miraTxt = Instance.new("TextLabel")
miraTxt.BackgroundTransparency = 1
miraTxt.Size = UDim2.fromScale(1, 1)
miraTxt.Font = Enum.Font.GothamBold
miraTxt.TextXAlignment = Enum.TextXAlignment.Center
miraTxt.TextYAlignment = Enum.TextYAlignment.Center
miraTxt.Parent = mira

local function aplicarMira()
	mira.Visible = miraAtiva
	mira.Size = UDim2.fromOffset(miraTam, miraTam)
	local cruz = (miraForma == "CRUZ")
	miraH.Visible, miraV.Visible = cruz, cruz
	miraH.BackgroundColor3, miraV.BackgroundColor3 = miraCor, miraCor
	miraTxt.Visible = not cruz
	if not cruz then miraTxt.Text = miraForma end
	miraTxt.TextSize = miraTam
	miraTxt.TextColor3 = miraCor
end

------------------------------------------------------------
-- OPÇÕES DAS ABAS
------------------------------------------------------------
local FORMAS = {
	{ "Cruz", "CRUZ" }, { "Coração", "\u{2665}" }, { "Estrela", "\u{2605}" },
	{ "Bolinha", "\u{25CF}" }, { "Losango", "\u{25C6}" }, { "X", "\u{2716}" },
	{ "Mais grosso", "\u{271A}" }, { "Ponto", "\u{2022}" },
}
local CATEGORIAS = {
	{ "Loja", { "loja", "shop", "store", "mercad", "market", "comprar", "buy" } },
	{ "Lockpick", { "lockpick", "lock pick", "gazua", "ganzua" } },
	{ "Armas", { "arma", "gun", "pistol", "rifle", "weapon", "glock", "faca", "knife" } },
	{ "Roubo", { "roubar", "robbery", "assalt", "atm", "caixa eletr" } },
	{ "Emprego", { "emprego", "trabalh", "contrat", "job" } },
}
local JOBS = {
	{ "Pegar emprego", { "emprego", "trabalh", "contrat", "job" } },
	{ "Entregador", { "pedido", "entreg", "delivery", "produto", "encomenda", "pizza", "order" } },
	{ "Lixeiro (rota)", { "coleta", "lixo", "trash", "garbage", "recolh" } },
	{ "Caminhoneiro", { "carga", "cargo", "frete", "caminh", "truck", "carreg", "descarreg", "load" } },
	{ "Mecanico", { "repar", "conserto", "mecan", "mecân", "repair", "chamado", "fix" } },
}
local OPC_JOBS = {}
for i, j in ipairs(JOBS) do OPC_JOBS[i] = { j[1], i } end
local OPC_CATEGORIAS = {}
for i, c in ipairs(CATEGORIAS) do OPC_CATEGORIAS[i] = { c[1], i } end

-- ESP
do
	local c1 = novoCard(1, 1)
	criarToggle(c1, "ESP Esqueleto", function(v) espEsqueleto = v end)
	criarToggle(c1, "ESP Linha", function(v) espLinha = v end)
	criarToggle(c1, "ESP Caixa", function(v) espCaixa = v end)
	criarToggle(c1, "ESP Nome", function(v) espNome = v end)
	criarToggle(c1, "ESP Vida", function(v) espVida = v end)

	local c2 = novoCard(1, 2)
	criarSeletor(c2, "Cor esqueleto", PALETA, 1, function(c) corEsqueleto = c end, true)
	criarSeletor(c2, "Cor linha", PALETA, 1, function(c) corLinha = c end, true)
	criarSeletor(c2, "Cor caixa", PALETA, 1, function(c) corCaixa = c end, true)
	criarSeletor(c2, "Cor nome", PALETA, 10, function(c) corNome = c end, true)
	criarSlider(c2, "Espessura", 1, 5, espGrossura, "", function(v) espGrossura = v end)
	criarSlider(c2, "Distância máx", 100, 3000, espDistMax, "", function(v) espDistMax = v end)
end

-- AIM
do
	local c1 = novoCard(2, 1)
	criarToggle(c1, "Aim FOV", function(v) aimAtivo = v end)
	criarSlider(c1, "Tamanho FOV", 40, 300, fovRaio, "", function(v) fovRaio = v end)
	criarSlider(c1, "Força", 1, 100, aimForca, "%", function(v) aimForca = v end)
	criarSeletor(c1, "Cor FOV", PALETA, 1, function(c) fovCor = c; fovStroke.Color = c end, true)

	local c2 = novoCard(2, 2)
	criarToggle(c2, "Mira customizada", function(v) miraAtiva = v; aplicarMira() end)
	criarSeletor(c2, "Forma", FORMAS, 1, function(g) miraForma = g; aplicarMira() end, false)
	criarSlider(c2, "Tamanho mira", 6, 80, miraTam, "", function(v) miraTam = v; aplicarMira() end)
	criarSeletor(c2, "Cor mira", PALETA, 2, function(c) miraCor = c; aplicarMira() end, true)
end

-- FARM (só Lixeiro)
do
	local c1 = novoCard(3, 1)
	criarToggle(c1, "Auto Lixeiro", function(v)
		lixeiroAtivo = v
		farmGeracao = farmGeracao + 1 -- cancela a caminhada atual
		if v then
			if LIXO.inicio == 0 then LIXO.inicio = tick() end
		else
			pararMovimento()
			setStatusLixo("Parado")
		end
	end)
	criarSlider(c1, "Lixos por entrega", 1, 10, lixosPorEntrega, "", function(v) lixosPorEntrega = v end)
	setStatusLixo = criarStatus(c1, "Parado")
	LIXO.setSessao = criarStatus(c1, "Sessão: 0 lixos")

	local cV = novoCard(3, 1)
	criarToggle(cV, "Auto Revistar", function(v)
		revistarAtivo = v
		setStatusRevista(v and "Ligado: ninguém perto" or "Desligado")
	end)
	criarSlider(cV, "Distância revista", 4, 30, revistaDist, "", function(v) revistaDist = v end)
	criarToggle(cV, "Auto Aceitar Revista", function(v)
		aceitarAtivo = v
		setStatusRevista(v and "Aceitar revista: ligado" or "Desligado")
	end)
	setStatusRevista = criarStatus(cV, "Desligado")

	local cR = novoCard(3, 2)
	criarToggle(cR, "Auto Rouba", function(v)
		roubaAtivo = v
		setStatusRouba(v and "Aguardando assalto..." or "Desligado")
	end)
	setStatusRouba = criarStatus(cR, "Desligado")
	setTextoCarro = criarBotao(cR, "Ir andando até um carro", function() acaoTpCarro() end)


	local c2 = novoCard(3, 2)
	criarToggle(c2, "Anti-AFK", function(v) LIXO.antiAfk = v end)
	criarToggle(c2, "Reserva executor (+risco)", function(v) LIXO.reserva = v end)
	criarBotao(c2, "Zerar sacola (0)", function()
		LIXO.carregados = 0
		setStatusLixo("Sacola zerada")
	end)
	criarBotao(c2, "Zerar estatísticas", function()
		LIXO.coletados, LIXO.entregas = 0, 0
		LIXO.inicio = lixeiroAtivo and tick() or 0
		LIXO.setSessao("Sessão: 0 lixos")
	end)
	criarBotao(c2, "Listar prompts (F9)", function() LIXO.listar() end)
end

-- LOCAIS
do
	local c1 = novoCard(4, 1)
	criarSeletor(c1, "Categoria", OPC_CATEGORIAS, 1, function(i) catIdx = i; itensScan = 0 end, false)
	criarBotao(c1, "Ir andando: mais perto", function() acaoTpLocal() end)
	criarBotao(c1, "Voltar andando", function() acaoVoltar() end)
	criarToggle(c1, "Mostrar itens (ESP)", function(v) itensEsp = v; itensScan = 0 end)
	setStatusLocal = criarStatus(c1, "Escolha a categoria")

	local c2 = novoCard(4, 2)
	criarBotao(c2, "Parar de andar", function() acaoParar() end)
	criarBotao(c2, "Salvar posição", function() acaoSalvar() end)
	criarBotao(c2, "Ir andando à posição salva", function() acaoIrSalvo() end)
end

selecionar(1)

------------------------------------------------------------
-- DESENHO 2D (ESP)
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

local objetos = {}

local function criarObjetos(plr)
	if plr == meuJogador or objetos[plr] or not ativo then return end
	local pasta = Instance.new("Folder")
	pasta.Name = plr.Name
	pasta.Parent = overlay

	local o = { pasta = pasta, ossos = {} }
	for i = 1, 14 do o.ossos[i] = novaLinha(pasta, corEsqueleto) end
	o.tracer = novaLinha(pasta, corLinha)

	local cx = Instance.new("Frame")
	cx.BackgroundTransparency = 1
	cx.BorderSizePixel = 0
	cx.Visible = false
	cx.Parent = pasta
	o.caixaStroke = Instance.new("UIStroke")
	o.caixaStroke.Parent = cx
	o.caixa = cx

	local nm = Instance.new("TextLabel")
	nm.AnchorPoint = Vector2.new(0.5, 1)
	nm.BackgroundTransparency = 1
	nm.Size = UDim2.fromOffset(220, 14)
	nm.Font = Enum.Font.GothamBold
	nm.TextSize = 11
	nm.TextStrokeTransparency = 0.4
	nm.Visible = false
	nm.Parent = pasta
	o.nome = nm

	o.vidaBg = Instance.new("Frame")
	o.vidaBg.BackgroundColor3 = Color3.new(0, 0, 0)
	o.vidaBg.BackgroundTransparency = 0.4
	o.vidaBg.BorderSizePixel = 0
	o.vidaBg.Visible = false
	o.vidaBg.Parent = pasta
	o.vida = Instance.new("Frame")
	o.vida.BorderSizePixel = 0
	o.vida.Visible = false
	o.vida.Parent = pasta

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
	o.nome.Visible = false
	o.vidaBg.Visible = false
	o.vida.Visible = false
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

	local dist = (cam.CFrame.Position - root.Position).Magnitude
	if dist > espDistMax then return end

	if espEsqueleto then
		local ossos = hum.RigType == Enum.HumanoidRigType.R15 and OSSOS_R15 or OSSOS_R6
		for i, par in ipairs(ossos) do
			local pa, pb = char:FindFirstChild(par[1]), char:FindFirstChild(par[2])
			if pa and pb then
				local va = cam:WorldToViewportPoint(pa.Position)
				local vb = cam:WorldToViewportPoint(pb.Position)
				if va.Z > 0 and vb.Z > 0 then
					o.ossos[i].BackgroundColor3 = corEsqueleto
					ligar(o.ossos[i], Vector2.new(va.X, va.Y), Vector2.new(vb.X, vb.Y), espGrossura)
				end
			end
		end
	end

	if espLinha then
		local base = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
		if base.Z > 0 then
			o.tracer.BackgroundColor3 = corLinha
			ligar(o.tracer, Vector2.new(vp.X / 2, vp.Y), Vector2.new(base.X, base.Y), math.max(1, espGrossura - 1))
		end
	end

	if espCaixa or espNome or espVida then
		local topo = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
		local base = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3, 0))
		if topo.Z > 0 and base.Z > 0 then
			local h = math.abs(base.Y - topo.Y)
			local w = h * 0.55
			local cx = (topo.X + base.X) / 2
			if espCaixa then
				o.caixa.Position = UDim2.fromOffset(cx - w / 2, topo.Y)
				o.caixa.Size = UDim2.fromOffset(w, h)
				o.caixaStroke.Color = corCaixa
				o.caixaStroke.Thickness = math.max(1, espGrossura * 0.75)
				o.caixa.Visible = true
			end
			if espNome then
				o.nome.Text = plr.DisplayName .. " [" .. math.floor(dist) .. "m]"
				o.nome.TextColor3 = corNome
				o.nome.Position = UDim2.fromOffset(cx, topo.Y - 2)
				o.nome.Visible = true
			end
			if espVida then
				local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				o.vidaBg.Position = UDim2.fromOffset(cx - w / 2 - 6, topo.Y)
				o.vidaBg.Size = UDim2.fromOffset(3, h)
				o.vidaBg.Visible = true
				o.vida.BackgroundColor3 = Color3.fromRGB(235, 40, 50):Lerp(Color3.fromRGB(40, 220, 90), frac)
				o.vida.Position = UDim2.fromOffset(cx - w / 2 - 6, topo.Y + h * (1 - frac))
				o.vida.Size = UDim2.fromOffset(3, h * frac)
				o.vida.Visible = true
			end
		end
	end
end

-- Rótulos dos itens detectados (aba Teleporte)
local itensLista, itensLabels = {}, {}
local function atualizarItens(cam)
	if not itensEsp then
		for _, l in ipairs(itensLabels) do l.Visible = false end
		return
	end
	if tick() - itensScan > 4 then
		itensScan = tick()
		itensLista = scanLocais(catIdx)
	end
	for i, it in ipairs(itensLista) do
		if i > 50 then break end
		local l = itensLabels[i]
		if not l then
			l = Instance.new("TextLabel")
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.BackgroundTransparency = 1
			l.Size = UDim2.fromOffset(200, 14)
			l.Font = Enum.Font.GothamBold
			l.TextSize = 11
			l.TextColor3 = Color3.fromRGB(255, 220, 40)
			l.TextStrokeTransparency = 0.3
			l.Visible = false
			l.Parent = overlay
			itensLabels[i] = l
		end
		local p = cam:WorldToViewportPoint(it.pos)
		if p.Z > 0 then
			l.Position = UDim2.fromOffset(p.X, p.Y)
			l.Text = it.nome .. " [" .. math.floor((cam.CFrame.Position - it.pos).Magnitude) .. "m]"
			l.Visible = true
		else
			l.Visible = false
		end
	end
	for i = math.min(#itensLista, 50) + 1, #itensLabels do itensLabels[i].Visible = false end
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

	mira.Position = UDim2.fromOffset(centro.X, centro.Y)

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

	if espEsqueleto or espLinha or espCaixa or espNome or espVida then
		desenhando = true
		for plr, o in pairs(objetos) do
			atualizarJogador(cam, vp, plr, o)
		end
	elseif desenhando then
		desenhando = false
		for _, o in pairs(objetos) do ocultar(o) end
	end

	atualizarItens(cam)
end)

------------------------------------------------------------
-- AUTO LIXEIRO: anda até o saco (pathfinding, velocidade normal do jogo),
-- pega como um jogador de verdade (segura o prompt pelo tempo certo, sem mexer
-- no alcance) e entrega na caçamba. Nunca teleporta e nunca muda o WalkSpeed.
------------------------------------------------------------
local PathfindingService = game:GetService("PathfindingService")

local PAL_ENTREGA = { "deliver", "entreg", "dumpster", "cacamba", "caçamba", "lixeira", "descart", "vender", "vend", "sell" }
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

-- distância em que o prompt realmente aparece pra você (sem aumentar nada)
local function alcanceReal(p)
	local ok, d = pcall(function() return p.MaxActivationDistance end)
	return math.max((ok and tonumber(d) or 10) - 1.5, 2)
end

-- Interage como o jogador: segura o prompt pelo tempo que o jogo pede.
-- A reserva do executor (fireproximityprompt) só roda se o toggle "Reserva executor" estiver ligado.
local function acionar(p)
	local hold = tonumber(p.HoldDuration) or 0
	local feito = pcall(function()
		p:InputHoldBegin()
		task.wait(hold + 0.1 + math.random() * 0.25)
		p:InputHoldEnd()
	end)
	task.wait(0.3)
	if LIXO.reserva and (not feito or (p.Parent and p.Enabled)) and fireproximityprompt then
		pcall(fireproximityprompt, p)
	end
end

pararMovimento = function()
	local char = meuJogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root then hum:MoveTo(root.Position) end -- cancela o MoveTo em andamento
end

local function cancelado(gen)
	return not ativo or not lixeiroAtivo or gen ~= farmGeracao
end

local function esperar(t, gen)
	local t0 = tick()
	while tick() - t0 < t do
		if cancelado(gen) then return end
		task.wait(0.1)
	end
end

-- Anda até perto de "pos" desviando de obstáculos. Devolve true se chegou.
local function irAte(hum, root, pos, alcance, gen)
	local function perto() return (root.Position - pos).Magnitude <= alcance end
	if perto() then return true end

	local path = PathfindingService:CreatePath({
		AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 6,
	})
	local ok = pcall(function() path:ComputeAsync(root.Position, pos) end)

	if ok and path.Status == Enum.PathStatus.Success then
		local wps = path:GetWaypoints()
		for i = 2, #wps do
			if cancelado(gen) then return false end
			local wp = wps[i]
			if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(wp.Position)
			local t0 = tick()
			while tick() - t0 < 2 do
				if cancelado(gen) then return false end
				if perto() then return true end
				if (root.Position - wp.Position).Magnitude < 3.5 then break end
				task.wait(0.08)
			end
			if (root.Position - wp.Position).Magnitude >= 4 then hum.Jump = true end -- travou: tenta pular
		end
		return perto() or (root.Position - pos).Magnitude <= alcance + 3
	end

	-- sem caminho calculado: anda reto por até 15s (nunca teleporta)
	hum:MoveTo(pos)
	local t0 = tick()
	while tick() - t0 < 15 do
		if cancelado(gen) then return false end
		if perto() then return true end
		task.wait(0.1)
	end
	return false
end

-- Lista no console (F9) os prompts mais próximos: serve pra ver como o jogo chama o lixo
LIXO.listar = function()
	local char = meuJogador.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local lista = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not ehPersonagem(d) then
			local pos = posDe(d)
			if pos then
				table.insert(lista, { p = d, dist = root and (pos - root.Position).Magnitude or 0 })
			end
		end
	end
	table.sort(lista, function(a, b) return a.dist < b.dist end)
	print("[VISION] " .. #lista .. " prompts no mapa (mostrando os 60 mais perto):")
	for i = 1, math.min(#lista, 60) do
		local p = lista[i].p
		local tipo = contem(textoPrompt(p), PAL_ENTREGA) and "CACAMBA" or (contem(textoPrompt(p), PAL_LIXO) and "LIXO" or "-")
		print(string.format("[VISION] %dm [%s] '%s' / '%s' | %s", math.floor(lista[i].dist), tipo,
			p.ActionText, p.ObjectText, p:GetFullName()))
	end
	setStatusLixo(#lista .. " prompts listados no console (F9)")
end

-- anti-AFK (opcional): evita ser expulso por ficar parado
do
	local ok, VU = pcall(function() return game:GetService("VirtualUser") end)
	conectar(meuJogador.Idled, function()
		if LIXO.antiAfk and ok then
			pcall(function()
				VU:CaptureController()
				VU:ClickButton2(Vector2.new())
			end)
		end
	end)
end

-- se morrer/renascer, a sacola esvazia
conectar(meuJogador.CharacterAdded, function() LIXO.carregados = 0 end)

-- memória própria do farm: guarda onde já viu lixo/caçamba (o jogo só carrega o que está perto)
local memoria, memUso = { lixo = {}, caca = {} }, {}
local function lembrar(tipo, pos)
	local k = math.floor(pos.X / 3) .. ":" .. math.floor(pos.Y / 3) .. ":" .. math.floor(pos.Z / 3)
	if not memoria[tipo][k] then memoria[tipo][k] = pos end
end
local function lembrado(tipo, origem)
	local melhor, dist, mk = nil, math.huge, nil
	for k, p in pairs(memoria[tipo]) do
		if tick() - (memUso[tipo .. k] or 0) > 120 then
			local d = (p - origem).Magnitude
			if d < dist then melhor, dist, mk = p, d, k end
		end
	end
	if mk then memUso[tipo .. mk] = tick() end
	return melhor
end

local function esperarAleatorio(a, b, gen)
	esperar(a + math.random() * (b - a), gen)
end

task.spawn(function()
	local sacos, entregas, ultimaBusca, intervalo = {}, {}, 0, 0
	local usados = {}
	local ateAPausa = math.random(6, 12) -- a cada X sacos faz uma pausa curta (como gente)
	while ativo do
		task.wait(0.4 + math.random() * 0.5)
		if lixeiroAtivo then
			local gen = farmGeracao
			local char = meuJogador.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				-- busca espaçada e com tempo variável (varrer o mapa toda hora chama atenção e pesa)
				if tick() - ultimaBusca > intervalo then
					sacos, entregas = varrerPrompts()
					ultimaBusca = tick()
					intervalo = 6 + math.random() * 5
					for _, it in ipairs(sacos) do
						local pp = posDe(it.prompt)
						if pp then lembrar("lixo", pp) end
					end
					for _, it in ipairs(entregas) do
						local pp = posDe(it.prompt)
						if pp then lembrar("caca", pp) end
					end
				end

				local entregar = LIXO.carregados >= lixosPorEntrega
				local alvo
				if not entregar then
					alvo = maisPerto(sacos, root, usados)
				end
				if not alvo and LIXO.carregados > 0 then
					entregar = true
					alvo = maisPerto(entregas, root, {})
				end

				if not alvo then
					-- nada carregado por perto: anda até um local onde já viu lixo/caçamba
					local lugar = lembrado(entregar and "caca" or "lixo", root.Position)
					if lugar then
						setStatusLixo(entregar and "Indo à área da caçamba..." or "Indo à área de lixo...")
						irAte(hum, root, lugar, 10, gen)
						ultimaBusca = 0
					else
						setStatusLixo(entregar and "Sem caçamba à vista. Ande pela cidade"
							or "Sem lixo à vista. Ande pela cidade")
					end
				else
					local pos = posDe(alvo.prompt)
					if pos then
						local alcance = math.max(alcanceReal(alvo.prompt) - math.random() * 0.8, 2)
						setStatusLixo((entregar and "Indo entregar" or "Indo pegar lixo")
							.. " (" .. LIXO.carregados .. "/" .. lixosPorEntrega .. ")")
						local chegou = irAte(hum, root, pos, alcance, gen)
						if not chegou and not cancelado(gen) then usados[alvo.prompt] = tick() end
						if chegou and not cancelado(gen) then
							pararMovimento()
							esperarAleatorio(0.4, 1.1, gen) -- tempo de "reação" antes de interagir
							if not cancelado(gen) then acionar(alvo.prompt) end
							if cancelado(gen) then
								-- desligou no meio: não conta
							elseif entregar then
								setStatusLixo("Entregando lixo...")
								LIXO.carregados = 0
								LIXO.entregas = LIXO.entregas + 1
								usados = {}
								esperarAleatorio(2.0, 3.8, gen)
							else
								LIXO.carregados = LIXO.carregados + 1
								LIXO.coletados = LIXO.coletados + 1
								usados[alvo.prompt] = tick()
								setStatusLixo("Coletando (" .. LIXO.carregados .. "/" .. lixosPorEntrega .. ")")
								esperarAleatorio(1.2, 2.8, gen)
								ateAPausa = ateAPausa - 1
								if ateAPausa <= 0 then
									ateAPausa = math.random(6, 12)
									setStatusLixo("Pausa curta...")
									esperarAleatorio(5, 14, gen)
								end
							end
						end
					end
				end
			end
		end
	end
end)

-- estatísticas da sessão (atualiza 1x por segundo)
task.spawn(function()
	while ativo do
		task.wait(1)
		if lixeiroAtivo and LIXO.inicio > 0 then
			local s = math.floor(tick() - LIXO.inicio)
			local hora = s > 30 and math.floor(LIXO.coletados * 3600 / s) or 0
			LIXO.setSessao(string.format("%d lixos | %d entregas | %02d:%02d:%02d | %d/h",
				LIXO.coletados, LIXO.entregas, s // 3600, (s % 3600) // 60, s % 60, hora))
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
-- LOCAIS: tudo é feito ANDANDO (pathfinding). Nenhum teleporte.
------------------------------------------------------------
local caminhadaId = 0
local origemCaminhada, posSalva = nil, nil

local function meuRoot()
	local char = meuJogador.Character
	return char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
end

-- Anda até "pos" desviando de obstáculos. Uma nova caminhada cancela a anterior.
local function caminharAte(pos, alcance, aoChegar)
	local root, hum = meuRoot()
	if not root or not hum then return end
	caminhadaId = caminhadaId + 1
	local id = caminhadaId
	origemCaminhada = root.Position
	task.spawn(function()
		local function cancelado() return not ativo or id ~= caminhadaId end
		local function perto() return (root.Position - pos).Magnitude <= alcance end

		local path = PathfindingService:CreatePath({
			AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 6,
		})
		local ok = pcall(function() path:ComputeAsync(root.Position, pos) end)

		if ok and path.Status == Enum.PathStatus.Success then
			local wps = path:GetWaypoints()
			for i = 2, #wps do
				if cancelado() then return end
				local wp = wps[i]
				if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
				hum:MoveTo(wp.Position)
				local t0 = tick()
				while tick() - t0 < 2 do
					if cancelado() then return end
					if perto() then break end
					if (root.Position - wp.Position).Magnitude < 3.5 then break end
					task.wait(0.08)
				end
				if perto() then break end
				if (root.Position - wp.Position).Magnitude >= 4 then hum.Jump = true end
			end
		else
			-- sem rota calculada: anda reto por até 30s
			hum:MoveTo(pos)
			local t0 = tick()
			while tick() - t0 < 30 and not perto() do
				if cancelado() then return end
				task.wait(0.1)
			end
		end

		if not cancelado() and perto() and aoChegar then aoChegar() end
	end)
end

acaoParar = function()
	caminhadaId = caminhadaId + 1
	local root, hum = meuRoot()
	if root and hum then hum:MoveTo(root.Position) end
	setStatusLocal("Parou")
end

-- Carros: modelos com VehicleSeat (ou nome de veículo) e sem motorista
local PAL_CARRO = { "car", "carro", "veiculo", "veículo", "vehicle", "moto", "bike", "truck", "caminh" }
local idxCarro = 0

local function listaCarros(root)
	local lista, vistos = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("VehicleSeat") or d:IsA("Seat") then
			local top = d:FindFirstAncestorOfClass("Model")
			while top and top.Parent and top.Parent:IsA("Model") do top = top.Parent end
			if top and not vistos[top] and not top:FindFirstChildOfClass("Humanoid") then
				local banco = top:FindFirstChildWhichIsA("VehicleSeat", true)
				if banco or contem(top.Name:lower(), PAL_CARRO) then
					vistos[top] = true
					local assento = banco or d
					if assento.Occupant == nil then
						table.insert(lista, { nome = top.Name, assento = assento,
							dist = (assento.Position - root.Position).Magnitude })
					end
				end
			end
		end
	end
	table.sort(lista, function(a, b) return a.dist < b.dist end)
	return lista
end

acaoTpCarro = function()
	local root, hum = meuRoot()
	if not root then return end
	local lista = listaCarros(root)
	if #lista == 0 then
		setTextoCarro("Nenhum carro livre")
		return
	end
	idxCarro = idxCarro % #lista + 1
	local c = lista[idxCarro]
	setTextoCarro("Indo: " .. c.nome .. " (" .. idxCarro .. "/" .. #lista .. ")")
	caminharAte(c.assento.Position, 5, function()
		if hum then pcall(function() c.assento:Sit(hum) end) end
		setTextoCarro("Chegou: " .. c.nome)
	end)
end

-- Locais/itens por categoria (prompts e Tools soltos no mapa)
scanLocais = function(idx)
	local cat = CATEGORIAS[idx]
	local lista = {}
	if not cat then return lista end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not ehPersonagem(d) then
			if contem(textoPrompt(d), cat[2]) then
				local pos = posDe(d)
				if pos then
					local nome = (d.Parent and d.Parent.Name or "?")
					if d.ActionText ~= "" then nome = nome .. " - " .. d.ActionText end
					table.insert(lista, { nome = nome, pos = pos })
				end
			end
		elseif d:IsA("Tool") and not d:FindFirstAncestorOfClass("Model") and contem(d.Name:lower(), cat[2]) then
			local h = d:FindFirstChild("Handle")
			if h and h:IsA("BasePart") then table.insert(lista, { nome = d.Name, pos = h.Position }) end
		end
	end
	return lista
end

local idxLocal = 0
acaoTpLocal = function()
	local root = meuRoot()
	if not root then return end
	local lista = scanLocais(catIdx)
	if #lista == 0 then
		setStatusLocal("Nada encontrado em " .. CATEGORIAS[catIdx][1])
		return
	end
	table.sort(lista, function(a, b)
		return (a.pos - root.Position).Magnitude < (b.pos - root.Position).Magnitude
	end)
	idxLocal = idxLocal % #lista + 1
	local it = lista[idxLocal]
	setStatusLocal("Indo: " .. it.nome .. " (" .. idxLocal .. "/" .. #lista .. ")")
	caminharAte(it.pos, 5, function() setStatusLocal("Chegou: " .. it.nome) end)
end

acaoVoltar = function()
	if origemCaminhada then
		setStatusLocal("Voltando...")
		caminharAte(origemCaminhada, 4, function() setStatusLocal("Voltou") end)
	else
		setStatusLocal("Nada pra voltar")
	end
end

acaoSalvar = function()
	local root = meuRoot()
	if root then
		posSalva = root.Position
		setStatusLocal("Posição salva")
	end
end

acaoIrSalvo = function()
	if posSalva then
		setStatusLocal("Indo pra posição salva...")
		caminharAte(posSalva, 4, function() setStatusLocal("Chegou na posição salva") end)
	else
		setStatusLocal("Nenhuma posição salva")
	end
end

------------------------------------------------------------
-- REVISTA: pede revista a quem chega perto + aceita pedidos de revista que chegam pra você
------------------------------------------------------------
local function iniciarRevista()
	local GuiService = game:GetService("GuiService")
	local PAL_REVISTA = { "revist", "frisk", "search", "vasculh" }

	-- 1) AUTO REVISTAR: acha a opção de revistar no jogador que está perto e aciona
	local cooldown, avisoLista = {}, {}

	task.spawn(function()
		while ativo do
			task.wait(0.4)
			if revistarAtivo then
				local root = meuRoot()
				if root then
					local alguemPerto = false
					for _, plr in ipairs(Players:GetPlayers()) do
						local char = plr ~= meuJogador and plr.Character
						local r2 = char and char:FindFirstChild("HumanoidRootPart")
						local h2 = char and char:FindFirstChildOfClass("Humanoid")
						if r2 and h2 and h2.Health > 0 and (r2.Position - root.Position).Magnitude <= revistaDist then
							alguemPerto = true
							if tick() - (cooldown[plr] or 0) > 8 then
								local alvo = nil
								for _, d in ipairs(char:GetDescendants()) do
									if d:IsA("ProximityPrompt") and d.Enabled and contem(textoPrompt(d), PAL_REVISTA) then
										alvo = d
										break
									end
								end
								if alvo then
									cooldown[plr] = tick()
									pcall(function()
										alvo.MaxActivationDistance = math.max(alvo.MaxActivationDistance, revistaDist)
										alvo.RequiresLineOfSight = false
									end)
									acionar(alvo)
									setStatusRevista("Pediu revista: " .. plr.DisplayName)
								elseif tick() - (avisoLista[plr] or 0) > 20 then
									avisoLista[plr] = tick()
									warn("[VISION] Revistar: nao achei a opcao de revistar em " .. plr.Name .. ". Prompts do personagem:")
									for _, d in ipairs(char:GetDescendants()) do
										if d:IsA("ProximityPrompt") then
											warn("[VISION]", d.Name, "|", d.ActionText, "|", d.ObjectText, "|", d:GetFullName())
										end
									end
									setStatusRevista("Sem opção de revistar em " .. plr.DisplayName .. " (veja F9)")
								end
							end
						end
					end
					if not alguemPerto then setStatusRevista("Ligado: ninguém perto") end
				end
			end
		end
	end)

	-- 2) AUTO ACEITAR: acha o aviso "X quer te revistar" e aperta Aceitar
	local function textoDoBotao(b)
		local t = b:IsA("TextButton") and b.Text or ""
		for _, c in ipairs(b:GetDescendants()) do
			if c:IsA("TextLabel") then t = t .. " " .. c.Text end
		end
		return t:lower()
	end

	local function ehAceitar(t)
		local limpo = t:match("^%s*(.-)%s*$")
		return limpo:find("aceit", 1, true) ~= nil or limpo:find("accept", 1, true) ~= nil
			or limpo == "sim" or limpo == "yes" or limpo == "ok"
	end

	-- devolve botão, texto do aviso e o painel onde ele está
	local function acharPedido()
		for _, d in ipairs(playerGui:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text ~= "" and not ehMeu(d) then
				if contem(d.Text:lower(), PAL_REVISTA) and guiVisivel(d) then
					local cont = d
					for _ = 1, 4 do
						local pai = cont.Parent
						if pai and pai:IsA("GuiObject") then cont = pai end
					end
					for _, b in ipairs(cont:GetDescendants()) do
						if (b:IsA("TextButton") or b:IsA("ImageButton")) and guiVisivel(b) and ehAceitar(textoDoBotao(b)) then
							return b, d, cont
						end
					end
					return nil, d, cont
				end
			end
		end
		return nil
	end

	local function clicar(btn)
		local feito = false
		if getconnections then
			for _, sinal in ipairs({ btn.MouseButton1Click, btn.Activated }) do
				local ok, cs = pcall(getconnections, sinal)
				if ok and cs then
					for _, c in ipairs(cs) do
						if pcall(function() c:Fire() end) then feito = true end
					end
				end
			end
		end
		if not feito and firesignal then
			feito = pcall(firesignal, btn.MouseButton1Click)
			pcall(firesignal, btn.Activated)
		end
		if not feito and VIM then
			pcall(function()
				local p = btn.AbsolutePosition + btn.AbsoluteSize / 2
				local inset = GuiService:GetGuiInset()
				VIM:SendMouseButtonEvent(p.X + inset.X, p.Y + inset.Y, 0, true, game, 0)
				task.wait(0.05)
				VIM:SendMouseButtonEvent(p.X + inset.X, p.Y + inset.Y, 0, false, game, 0)
			end)
		end
	end

	local ultClique, avisou = 0, false
	task.spawn(function()
		while ativo do
			task.wait(0.4)
			if aceitarAtivo and tick() - ultClique > 2 then
				local btn, lbl, cont = acharPedido()
				if btn then
					ultClique = tick()
					avisou = false
					clicar(btn)
					setStatusRevista("Aceitou: " .. lbl.Text:sub(1, 40))
				elseif lbl then
					if not avisou then
						avisou = true
						warn("[VISION] Aceitar revista: achei o aviso mas nao o botao Aceitar. Elementos:")
						for _, o in ipairs(cont:GetDescendants()) do
							warn("[VISION]", o.ClassName, o:GetFullName(), o:IsA("TextLabel") and o.Text or "")
						end
					end
				else
					avisou = false
				end
			end
		end
	end)
end
iniciarRevista()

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
