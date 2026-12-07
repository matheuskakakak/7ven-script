-- VISION HUB | ESP + Aim + Farm + Mapa/GPS + Revista (menu azul e preto)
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

local nomes = { "ESP", "Aim", "Farm", "Locais", "Mapa", "Otimizar" }
local icones = { "\u{25C6}", "\u{271A}", "\u{2605}", "\u{25CF}", "\u{25B2}", "\u{25A0}" } -- losango, cruz, estrela, bolinha, triângulo (monocromáticos)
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
local lixeiroAtivo, lixosPorEntrega, alcanceColeta = false, 10, 15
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

-- FARM
do
	local c1 = novoCard(3, 1)
	criarToggle(c1, "Auto Lixeiro", function(v)
		lixeiroAtivo = v
		farmGeracao = farmGeracao + 1 -- cancela a caminhada atual
		if not v then
			pararMovimento()
			setStatusLixo("Parado")
		end
	end)
	criarSlider(c1, "Lixos por entrega", 1, 10, lixosPorEntrega, "", function(v) lixosPorEntrega = v end)
	criarSlider(c1, "Alcance da coleta", 5, 30, alcanceColeta, "", function(v) alcanceColeta = v end)
	setStatusLixo = criarStatus(c1, "Parado")

	local c2 = novoCard(3, 2)
	criarToggle(c2, "Auto Rouba", function(v)
		roubaAtivo = v
		setStatusRouba(v and "Aguardando assalto..." or "Desligado")
	end)
	setStatusRouba = criarStatus(c2, "Desligado")
	setTextoCarro = criarBotao(c2, "Ir andando até um carro", function() acaoTpCarro() end)

	local c3 = novoCard(3, 2)
	criarToggle(c3, "Auto Trabalho", function(v)
		autoJobAtivo = v
		jobScan = 0
		if not v then acaoParar() end
		setStatusJob(v and "Procurando..." or "Parado")
	end)
	criarSeletor(c3, "Trabalho", OPC_JOBS, 1, function(i) jobIdx = i; jobScan = 0 end, false)
	criarBotao(c3, "Listar prompts (F9)", function() acaoListar() end)
	setStatusJob = criarStatus(c3, "Parado")

	local c4 = novoCard(3, 1)
	criarToggle(c4, "Auto Revistar", function(v)
		revistarAtivo = v
		setStatusRevista(v and "Ligado: ninguém perto" or "Desligado")
	end)
	criarSlider(c4, "Distância revista", 4, 30, revistaDist, "", function(v) revistaDist = v end)
	criarToggle(c4, "Auto Aceitar Revista", function(v)
		aceitarAtivo = v
		setStatusRevista(v and "Aceitar revista: ligado" or "Desligado")
	end)
	setStatusRevista = criarStatus(c4, "Desligado")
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
-- AUTO LIXEIRO: pega o saco, desvia de obstáculos (pathfinding) e entrega na caçamba
------------------------------------------------------------
local PathfindingService = game:GetService("PathfindingService")

local TEMPO_COLETA = 2.5   -- espera depois de pegar um saco (barra "Collecting trash...")
local TEMPO_ENTREGA = 2.5  -- espera depois de entregar ("Delivering trash...")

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

-- "Hitbox" maior: aumenta a distância de ativação do prompt e libera a linha de visão
local function aumentarAlcance(p)
	pcall(function()
		if p.MaxActivationDistance < alcanceColeta then p.MaxActivationDistance = alcanceColeta end
		p.RequiresLineOfSight = false
	end)
end

local function acionar(p)
	aumentarAlcance(p)
	local hold = p.HoldDuration
	pcall(function() p.HoldDuration = 0 end)
	if fireproximityprompt then pcall(fireproximityprompt, p) end
	pcall(function() p.HoldDuration = hold end)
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

task.spawn(function()
	local sacos, entregas, ultimaBusca = {}, {}, 0
	local usados, carregados = {}, 0
	while ativo do
		task.wait(0.3)
		if lixeiroAtivo then
			local gen = farmGeracao
			local char = meuJogador.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				if tick() - ultimaBusca > 3 then
					sacos, entregas = varrerPrompts()
					ultimaBusca = tick()
					for _, it in ipairs(sacos) do aumentarAlcance(it.prompt) end
					for _, it in ipairs(entregas) do aumentarAlcance(it.prompt) end
				end

				local entregar = carregados >= lixosPorEntrega
				local alvo
				if not entregar then
					alvo = maisPerto(sacos, root, usados)
				end
				if not alvo and carregados > 0 then
					entregar = true
					alvo = maisPerto(entregas, root, {})
				end

				if not alvo then
					setStatusLixo("Procurando " .. (entregar and "a caçamba" or "lixo") .. "...")
				else
					local pos = posDe(alvo.prompt)
					if pos then
						local alcance = math.max(alcanceColeta, 4)
						mapaDestinoAuto(pos, entregar and "Caçamba" or "Lixo")
						setStatusLixo((entregar and "Indo vender" or "Indo pegar lixo") .. " (" .. carregados .. "/" .. lixosPorEntrega .. ")")
						local chegou = irAte(hum, root, pos, alcance, gen)
						if not chegou and not cancelado(gen) then usados[alvo.prompt] = tick() end
						if chegou and not cancelado(gen) then
							acionar(alvo.prompt)
							if entregar then
								setStatusLixo("Vendendo lixo...")
								carregados, usados = 0, {}
								esperar(TEMPO_ENTREGA, gen)
							else
								carregados = carregados + 1
								usados[alvo.prompt] = tick()
								setStatusLixo("Coletando (" .. carregados .. "/" .. lixosPorEntrega .. ")")
								esperar(TEMPO_COLETA, gen)
							end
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
-- AUTO TRABALHO (genérico): anda até o ponto de interação mais perto da categoria e interage
------------------------------------------------------------
local jobCache, jobUsados = { lista = {}, idx = 0, t = 0 }, {}

local function scanPrompts(idx)
	local cat = JOBS[idx]
	local lista = {}
	if not cat then return lista end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not ehPersonagem(d) and contem(textoPrompt(d), cat[2]) then
			local pos = posDe(d)
			if pos then
				table.insert(lista, { prompt = d, pos = pos, nome = (d.Parent and d.Parent.Name or "?") })
			end
		end
	end
	return lista
end

acaoListar = function()
	local n, vistos = 0, {}
	print("[VISION] ===== Prompts de interacao no mapa =====")
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and not ehPersonagem(d) then
			local linha = (d.Parent and d.Parent.Name or "?") .. " | acao: " .. d.ActionText .. " | objeto: " .. d.ObjectText
			if not vistos[linha] then
				vistos[linha] = true
				n = n + 1
				print("[VISION]", linha)
			end
		end
	end
	print("[VISION] ===== fim (" .. n .. ") =====")
	setStatusJob(n .. " prompts listados no console (F9)")
end

task.spawn(function()
	while ativo do
		task.wait(0.5)
		if autoJobAtivo then
			local root, hum = meuRoot()
			if root and hum and hum.Health > 0 then
				if jobCache.idx ~= jobIdx or tick() - jobCache.t > 4 or jobScan == 0 then
					jobCache = { lista = scanPrompts(jobIdx), idx = jobIdx, t = tick() }
					jobScan = tick()
				end
				local alvo, dist = nil, math.huge
				for _, it in ipairs(jobCache.lista) do
					local p = it.prompt
					if p.Parent and p.Enabled and not (jobUsados[p] and tick() - jobUsados[p] < 6) then
						local pos = posDe(p)
						if pos then
							local d = (pos - root.Position).Magnitude
							if d < dist then alvo, dist = it, d end
						end
					end
				end

				if not alvo then
					-- sem prompt carregado: usa um local lembrado no mapa e vai andando até lá
					local lembrado = mapaLembrado(jobIdx, root.Position)
					if lembrado then
						setStatusJob("Indo ao local do mapa: " .. lembrado.nome)
						mapaDestinoAuto(lembrado.pos, lembrado.nome)
						local chegou2 = false
						caminharAte(lembrado.pos, 25, function() chegou2 = true end)
						local t1 = tick()
						while ativo and autoJobAtivo and not chegou2 and tick() - t1 < 60 do task.wait(0.3) end
						jobScan = 0 -- força nova busca ao chegar
					else
						setStatusJob("Nenhum alvo: " .. JOBS[jobIdx][1])
						task.wait(2)
					end
				else
					mapaDestinoAuto(alvo.pos, alvo.nome)
					aumentarAlcance(alvo.prompt)
					setStatusJob("Indo: " .. alvo.nome)
					local chegou = false
					caminharAte(alvo.pos, math.max(alcanceColeta, 4), function() chegou = true end)
					local t0 = tick()
					while ativo and autoJobAtivo and not chegou and tick() - t0 < 45 do task.wait(0.2) end
					jobUsados[alvo.prompt] = tick()
					if chegou and autoJobAtivo then
						acionar(alvo.prompt)
						setStatusJob("Interagindo: " .. alvo.nome)
						task.wait(3)
					end
				end
			end
		end
	end
end)

------------------------------------------------------------
-- MAPA + GPS (aba Mapa)
-- Desenha ruas e prédios vistos de cima, marca lojas/empregos/etc., traça rotas
-- e guarda o que já foi visto (o jogo só carrega o que está perto de você).
------------------------------------------------------------
local function iniciarMapa()
	local HttpService = game:GetService("HttpService")
	local PAG = paginas[5]
	local MW, MH = 385, 190

	-- Categorias do mapa (reaproveita as palavras das outras abas). A ordem decide o empate.
	local MCATS = {
		{ nome = "Emprego",  cor = Color3.fromRGB(40, 220, 90),   pal = JOBS[1][2] },
		{ nome = "Loja",     cor = Color3.fromRGB(255, 220, 40),  pal = CATEGORIAS[1][2] },
		{ nome = "Armas",    cor = Color3.fromRGB(255, 90, 200),  pal = CATEGORIAS[3][2] },
		{ nome = "Lockpick", cor = Color3.fromRGB(255, 255, 255), pal = CATEGORIAS[2][2] },
		{ nome = "Roubo",    cor = Color3.fromRGB(235, 40, 50),   pal = CATEGORIAS[4][2] },
		{ nome = "Entrega",  cor = Color3.fromRGB(0, 220, 255),   pal = JOBS[2][2] },
		{ nome = "Lixeiro",  cor = Color3.fromRGB(255, 140, 30),  pal = JOBS[3][2] },
		{ nome = "Caminhão", cor = Color3.fromRGB(190, 140, 90),  pal = JOBS[4][2] },
		{ nome = "Mecânico", cor = Color3.fromRGB(150, 80, 255),  pal = JOBS[5][2] },
	}
	local JOB_CAT = { 1, 6, 7, 8, 9 } -- cada trabalho do Auto Trabalho -> categoria do mapa

	local setStatusMapa, setStatusGps = function() end, function() end

	local pontos, marcadores = {}, {}
	local terreno, nTerreno = {}, 0
	local filtro, gpsCat = 0, 1
	local ocultarTerreno, ocultarJogadores, gpsFarm = false, false, false
	local zoom, centro, seguir = 0.25, Vector2.new(0, 0), true
	local destino, pin = nil, nil
	local rotaPts, rotaDist, rotaOk, rotaT, calculando = {}, 0, false, 0, false
	local escaneando, ultScan, ultNovos, ultNovosT = false, 0, 0, 0
	local explorando = false
	local setExplorar = function() end
	local ROTA_COR = Color3.fromRGB(90, 160, 255)

	----------------------------------------------------------
	-- Telas do mapa (terreno escala com o zoom; o resto não)
	----------------------------------------------------------
	local mapa = Instance.new("Frame")
	mapa.Position = UDim2.fromOffset(12, 10)
	mapa.Size = UDim2.fromOffset(MW, MH)
	mapa.BackgroundColor3 = Color3.fromRGB(8, 12, 24)
	mapa.BorderSizePixel = 0
	mapa.ClipsDescendants = true
	mapa.Active = true
	mapa.Parent = PAG
	arredondar(mapa, 10)
	borda(mapa, BORDA, 0.4)

	local function camada(z, tamanho)
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Size = tamanho or UDim2.fromScale(1, 1)
		f.ZIndex = z
		f.Parent = mapa
		return f
	end

	local mundo = camada(1, UDim2.fromOffset(0, 0))
	local escalaNo = Instance.new("Frame")
	escalaNo.BackgroundTransparency = 1
	escalaNo.BorderSizePixel = 0
	escalaNo.Size = UDim2.fromOffset(0, 0)
	escalaNo.Parent = mundo
	local uiEsc = Instance.new("UIScale")
	uiEsc.Scale = zoom
	uiEsc.Parent = escalaNo

	local camRota, camMarc, camJog = camada(2), camada(3), camada(4)

	local pinLbl = texto(camMarc, "\u{25BC}", 18, Color3.new(1, 1, 1), true, true)
	pinLbl.AnchorPoint = Vector2.new(0.5, 1)
	pinLbl.Size = UDim2.fromOffset(20, 20)
	pinLbl.TextStrokeTransparency = 0.2
	pinLbl.Visible = false
	pinLbl.ZIndex = 5

	local anel = Instance.new("Frame")
	anel.AnchorPoint = Vector2.new(0.5, 0.5)
	anel.Size = UDim2.fromOffset(20, 20)
	anel.BackgroundTransparency = 1
	anel.Visible = false
	anel.ZIndex = 4
	anel.Parent = camMarc
	arredondar(anel, 10)
	borda(anel, Color3.new(1, 1, 1), 0, 2)

	local euLbl = texto(camJog, "\u{25B2}", 16, Color3.new(1, 1, 1), true, true)
	euLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	euLbl.Size = UDim2.fromOffset(18, 18)
	euLbl.TextStrokeTransparency = 0
	euLbl.TextStrokeColor3 = ACENTO
	euLbl.Visible = false
	euLbl.ZIndex = 10

	-- Vector3 do mundo -> posição dentro do mapa
	local function mapaP(p)
		return Vector2.new(MW / 2 + (p.X - centro.X) * zoom, MH / 2 + (p.Z - centro.Y) * zoom)
	end

	local linhasRota = {}
	local function redesenhar()
		mundo.Position = UDim2.fromOffset(MW / 2 - centro.X * zoom, MH / 2 - centro.Y * zoom)
		uiEsc.Scale = zoom
		mundo.Visible = not ocultarTerreno

		for _, p in ipairs(marcadores) do
			local b = p.b
			if filtro == 0 or filtro == p.cat then
				local v = mapaP(p.pos)
				if v.X > -6 and v.X < MW + 6 and v.Y > -6 and v.Y < MH + 6 then
					b.Position = UDim2.fromOffset(v.X, v.Y)
					b.Visible = true
				else
					b.Visible = false
				end
			else
				b.Visible = false
			end
		end

		if pin then
			local v = mapaP(pin)
			pinLbl.Position = UDim2.fromOffset(v.X, v.Y)
			pinLbl.Visible = true
		else
			pinLbl.Visible = false
		end

		if destino then
			local v = mapaP(destino.pos)
			anel.Position = UDim2.fromOffset(v.X, v.Y)
			anel.Visible = true
		else
			anel.Visible = false
		end

		-- rota (linha azul; amarela quando é só linha reta)
		for i = 1, #linhasRota do linhasRota[i].Visible = false end
		local n = #rotaPts
		if destino and n >= 2 then
			local passo = math.max(1, math.ceil(n / 140))
			local anterior = mapaP(rotaPts[1])
			local i, seg = 1, 0
			while i < n do
				i = math.min(i + passo, n)
				local atual = mapaP(rotaPts[i])
				seg = seg + 1
				local l = linhasRota[seg]
				if not l then
					l = novaLinha(camRota, ROTA_COR)
					linhasRota[seg] = l
				end
				l.BackgroundColor3 = rotaOk and ROTA_COR or Color3.fromRGB(255, 200, 60)
				ligar(l, anterior, atual, 3)
				anterior = atual
			end
		end
	end

	----------------------------------------------------------
	-- Locais detectados (ficam guardados mesmo quando saem do alcance do jogo)
	----------------------------------------------------------
	local function adicionarPonto(cat, nome, pos)
		local k = cat .. ":" .. math.floor(pos.X / 3) .. ":" .. math.floor(pos.Y / 3) .. ":" .. math.floor(pos.Z / 3)
		if pontos[k] or #marcadores >= 500 then return false end
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(9, 9)
		b.BackgroundColor3 = MCATS[cat].cor
		b.BorderSizePixel = 0
		b.Visible = false
		b.Parent = camMarc
		arredondar(b, 5)
		borda(b, Color3.new(0, 0, 0), 0.1)
		local p = { cat = cat, nome = nome, pos = pos, b = b }
		pontos[k] = p
		table.insert(marcadores, p)
		return true
	end

	-- Salva/carrega os locais em arquivo (se o executor tiver writefile)
	local arquivo = "VISION_mapa_" .. tostring(game.PlaceId) .. ".json"
	local function salvar()
		if not writefile then return end
		local lista = {}
		for _, p in ipairs(marcadores) do
			table.insert(lista, { p.cat, p.nome, math.floor(p.pos.X), math.floor(p.pos.Y), math.floor(p.pos.Z) })
		end
		pcall(function() writefile(arquivo, HttpService:JSONEncode(lista)) end)
	end
	local function carregar()
		if not (readfile and isfile) then return end
		pcall(function()
			if not isfile(arquivo) then return end
			local lista = HttpService:JSONDecode(readfile(arquivo))
			for _, e in ipairs(lista) do
				if MCATS[e[1]] then adicionarPonto(e[1], e[2], Vector3.new(e[3], e[4], e[5])) end
			end
		end)
	end

	local function classificar(txt)
		for i, c in ipairs(MCATS) do
			if contem(txt, c.pal) then return i end
		end
		return nil
	end

	-- Varre o mapa: locais (prompts e itens soltos) + áreas grandes (ruas, chão, prédios)
	local function escanear()
		if escaneando then return end
		escaneando = true
		setStatusMapa("Escaneando o mapa...")
		task.spawn(function()
			local candidatos, novos, n, addT = {}, 0, 0, 0
			for _, d in ipairs(workspace:GetDescendants()) do
				n = n + 1
				if n % 1500 == 0 then
					task.wait()
					if not ativo then return end
				end
				if d:IsA("ProximityPrompt") then
					if not ehPersonagem(d) then
						local pos = posDe(d)
						local cat = pos and classificar(textoPrompt(d))
						if cat then
							local nome = d.Parent and d.Parent.Name or "?"
							if d.ActionText ~= "" then nome = nome .. " - " .. d.ActionText end
							if adicionarPonto(cat, nome:sub(1, 40), pos) then novos = novos + 1 end
						end
					end
				elseif d:IsA("Tool") then
					if not d:FindFirstAncestorOfClass("Model") then
						local h = d:FindFirstChild("Handle")
						local cat = h and h:IsA("BasePart") and classificar(d.Name:lower())
						if cat and adicionarPonto(cat, d.Name:sub(1, 40), h.Position) then novos = novos + 1 end
					end
				elseif d:IsA("BasePart") then
					local s = d.Size
					if d.Anchored and d.ClassName ~= "Terrain" and s.X >= 8 and s.Z >= 8 and s.X * s.Z >= 600
						and d.Transparency < 0.9 and d.CFrame.UpVector.Y > 0.9 then
						local p = d.Position
						local k = math.floor(p.X) .. ":" .. math.floor(p.Y) .. ":" .. math.floor(p.Z)
							.. ":" .. math.floor(s.X) .. ":" .. math.floor(s.Z)
						if not terreno[k] and not ehPersonagem(d) then
							local _, yaw = d.CFrame:ToOrientation()
							table.insert(candidatos, { k = k, p = p, s = s, yaw = yaw, cor = d.Color, area = s.X * s.Z })
						end
					end
				end
			end

			-- desenha as maiores áreas primeiro (até 1000 no total)
			table.sort(candidatos, function(a, b) return a.area > b.area end)
			for i, c in ipairs(candidatos) do
				if nTerreno >= 1500 or not ativo then break end
				if not terreno[c.k] then
					local f = Instance.new("Frame")
					f.AnchorPoint = Vector2.new(0.5, 0.5)
					f.Position = UDim2.fromOffset(c.p.X, c.p.Z)
					f.Size = UDim2.fromOffset(c.s.X, c.s.Z)
					f.Rotation = -math.deg(c.yaw)
					f.BackgroundColor3 = c.cor:Lerp(Color3.fromRGB(10, 14, 30), 0.4)
					f.BorderSizePixel = 0
					f.ZIndex = math.clamp(math.floor((c.p.Y + 100) / 5), 1, 200)
					f.Parent = escalaNo
					terreno[c.k] = { x = c.p.X, z = c.p.Z }
					nTerreno = nTerreno + 1
					addT = addT + 1
				end
				if i % 60 == 0 then task.wait() end
			end

			escaneando = false
			ultScan = tick()
			ultNovos, ultNovosT = novos, addT
			if novos > 0 then salvar() end
			setStatusMapa(#marcadores .. " locais | " .. nTerreno .. " áreas")
			redesenhar()
		end)
	end

	----------------------------------------------------------
	-- GPS: rota, destino e marcador
	----------------------------------------------------------
	local function atualizarRota()
		if calculando or not destino then return end
		local root = meuRoot()
		if not root then return end
		calculando = true
		local alvoPos = destino.pos
		task.spawn(function()
			local pts, ok = {}, false
			local path = PathfindingService:CreatePath({
				AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 8,
			})
			local okc = pcall(function() path:ComputeAsync(root.Position, alvoPos) end)
			if okc and path.Status == Enum.PathStatus.Success then
				for _, wp in ipairs(path:GetWaypoints()) do table.insert(pts, wp.Position) end
				ok = #pts >= 2
			end
			if not ok then pts = { root.Position, alvoPos } end
			if destino and destino.pos == alvoPos then
				rotaPts, rotaOk = pts, ok
				local d = 0
				for i = 2, #pts do d = d + (pts[i] - pts[i - 1]).Magnitude end
				rotaDist = d
			end
			rotaT = tick()
			calculando = false
			redesenhar()
		end)
	end

	local function definirDestino(pos, nome, cat)
		destino = { pos = pos, nome = nome, cat = cat }
		rotaPts = {}
		rotaT = 0
		setStatusGps((cat and ("[" .. MCATS[cat].nome .. "] ") or "") .. nome)
		atualizarRota()
		redesenhar()
	end

	local function alturaEm(x, z)
		local root = meuRoot()
		local baseY = root and root.Position.Y or 10
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local char = meuJogador.Character
		if char then params.FilterDescendantsInstances = { char } end
		local r = workspace:Raycast(Vector3.new(x, baseY + 80, z), Vector3.new(0, -400, 0), params)
		if r then return r.Position.Y + 3 end
		return baseY
	end

	-- Toque no mapa: marcador de local -> vira destino; chão vazio -> coloca o marcador (pin)
	local function tocar(posTela)
		local k = mapa.AbsoluteSize.X / MW
		local px = (posTela.X - mapa.AbsolutePosition.X) / k
		local py = (posTela.Y - mapa.AbsolutePosition.Y) / k
		local melhor, dist = nil, 14
		for _, p in ipairs(marcadores) do
			if p.b.Visible then
				local d = (Vector2.new(p.b.Position.X.Offset, p.b.Position.Y.Offset) - Vector2.new(px, py)).Magnitude
				if d < dist then melhor, dist = p, d end
			end
		end
		if melhor then
			definirDestino(melhor.pos, melhor.nome, melhor.cat)
		else
			local x = centro.X + (px - MW / 2) / zoom
			local z = centro.Y + (py - MH / 2) / zoom
			pin = Vector3.new(x, alturaEm(x, z), z)
			definirDestino(pin, "Marcador", nil)
		end
	end

	-- Arrastar = mover o mapa; toque rápido = marcar
	local arrastando, inicio, centroInicio, moveu = false, nil, nil, false
	mapa.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			arrastando, moveu = true, false
			inicio = input.Position
			centroInicio = centro
			bloqueioArrasto = true
			PAG.ScrollingEnabled = false
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					arrastando = false
					bloqueioArrasto = false
					PAG.ScrollingEnabled = true
					if not moveu then tocar(input.Position) end
				end
			end)
		end
	end)

	conectar(UserInputService.InputChanged, function(input)
		if arrastando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - inicio
			if d.Magnitude > 6 then moveu = true end
			if moveu then
				seguir = false
				local k = mapa.AbsoluteSize.X / MW
				centro = Vector2.new(centroInicio.X - (d.X / k) / zoom, centroInicio.Y - (d.Y / k) / zoom)
				redesenhar()
			end
		end
	end)

	----------------------------------------------------------
	-- Ações dos botões
	----------------------------------------------------------
	local function mudarZoom(f)
		zoom = math.clamp(zoom * f, 0.01, 3)
		redesenhar()
	end

	local function verTudo()
		local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
		local function inc(x, z)
			if x < minX then minX = x end
			if x > maxX then maxX = x end
			if z < minZ then minZ = z end
			if z > maxZ then maxZ = z end
		end
		for _, p in ipairs(marcadores) do inc(p.pos.X, p.pos.Z) end
		for _, t in pairs(terreno) do inc(t.x, t.z) end
		if minX == math.huge then
			setStatusMapa("Nada no mapa ainda. Toque em Atualizar.")
			return
		end
		seguir = false
		centro = Vector2.new((minX + maxX) / 2, (minZ + maxZ) / 2)
		zoom = math.clamp(math.min(MW / math.max(maxX - minX + 60, 1), MH / math.max(maxZ - minZ + 60, 1)), 0.01, 3)
		redesenhar()
	end

	local function centralizar()
		seguir = true
		local root = meuRoot()
		if root then centro = Vector2.new(root.Position.X, root.Position.Z) end
		redesenhar()
	end

	-- Percorre o mapa pedindo ao jogo que carregue cada região (sem te teleportar) e varre tudo
	local function explorar()
		if explorando then
			explorando = false
			setExplorar("Explorar mapa inteiro")
			setStatusMapa("Exploração parada")
			return
		end
		local root = meuRoot()
		if not root then return end
		explorando = true
		setExplorar("Parar exploração")
		task.spawn(function()
			local origem = root.Position
			local raio = 1024
			pcall(function() raio = workspace.StreamingTargetRadius end)
			local passo = math.max(200, math.floor(raio * 1.2))
			local ANEIS = 8

			local function varrer()
				while escaneando and ativo do task.wait(0.2) end
				escanear()
				repeat task.wait(0.2) until not escaneando or not ativo
				return ultNovos + ultNovosT
			end

			setStatusMapa("Varrendo a área ao redor...")
			varrer()

			if workspace.StreamingEnabled then
				local semNovidade = 0
				for anel = 1, ANEIS do
					if not explorando or not ativo then break end
					local novidade = 0
					for gx = -anel, anel do
						for gz = -anel, anel do
							if explorando and ativo and math.max(math.abs(gx), math.abs(gz)) == anel then
								local alvo = origem + Vector3.new(gx * passo, 0, gz * passo)
								pcall(function() meuJogador:RequestStreamAroundAsync(alvo, 4) end)
								novidade = novidade + varrer()
								setStatusMapa("Explorando: anel " .. anel .. "/" .. ANEIS .. " | "
									.. #marcadores .. " locais, " .. nTerreno .. " áreas")
								redesenhar()
							end
						end
					end
					if novidade == 0 then semNovidade = semNovidade + 1 else semNovidade = 0 end
					if semNovidade >= 2 then break end
				end
			end

			local completo = explorando
			explorando = false
			setExplorar("Explorar mapa inteiro")
			verTudo()
			setStatusMapa((completo and "Pronto: " or "Parado: ") .. #marcadores .. " locais | " .. nTerreno .. " áreas")
		end)
	end

	local function gpsMaisPerto()
		local root = meuRoot()
		if not root then return end
		local melhor, dist = nil, math.huge
		for _, p in ipairs(marcadores) do
			if p.cat == gpsCat then
				local d = (p.pos - root.Position).Magnitude
				if d < dist then melhor, dist = p, d end
			end
		end
		if melhor then
			definirDestino(melhor.pos, melhor.nome, melhor.cat)
		else
			setStatusGps("Nenhum local de " .. MCATS[gpsCat].nome .. " ainda. Atualize o mapa ou explore.")
		end
	end

	local function marcarAqui()
		local root = meuRoot()
		if not root then return end
		pin = root.Position
		setStatusGps("Marcador salvo na sua posição")
		redesenhar()
	end

	local function irAoMarcador()
		if not pin then
			setStatusGps("Sem marcador. Toque no mapa ou use Marcar minha posição.")
			return
		end
		definirDestino(pin, "Marcador", nil)
	end

	local function andarAteDestino()
		if not destino then
			setStatusGps("Sem destino. Toque no mapa.")
			return
		end
		local d = destino
		setStatusGps("Andando: " .. d.nome)
		caminharAte(d.pos, 5, function() setStatusGps("Chegou: " .. d.nome) end)
	end

	local function pararGps()
		acaoParar()
		destino = nil
		rotaPts = {}
		setStatusGps("GPS parado")
		redesenhar()
	end

	----------------------------------------------------------
	-- Ligação com o farm
	----------------------------------------------------------
	-- Auto Lixeiro / Auto Trabalho avisam o alvo atual e a rota aparece no mapa
	mapaDestinoAuto = function(pos, nome)
		if not gpsFarm then return end
		if destino and destino.auto and (destino.pos - pos).Magnitude < 3 then return end
		destino = { pos = pos, nome = "Farm: " .. nome, auto = true }
		rotaT = 0
		atualizarRota()
		redesenhar()
	end

	-- Quando o Auto Trabalho não acha o prompt (o jogo ainda não carregou aquela área),
	-- devolve um local lembrado no mapa para ele ir andando até lá
	mapaLembrado = function(jIdx, origem)
		local cat = JOB_CAT[jIdx]
		local melhor, dist = nil, math.huge
		for _, p in ipairs(marcadores) do
			if p.cat == cat and tick() - (p.usadoEm or 0) > 120 then
				local d = (p.pos - origem).Magnitude
				if d < dist then melhor, dist = p, d end
			end
		end
		if melhor then melhor.usadoEm = tick() end
		return melhor
	end

	----------------------------------------------------------
	-- Cards da aba
	----------------------------------------------------------
	local OPC_FILTRO = { { "Todos", Color3.new(1, 1, 1) } }
	local OPC_DEST = {}
	for _, c in ipairs(MCATS) do
		table.insert(OPC_FILTRO, { c.nome, c.cor })
		table.insert(OPC_DEST, { c.nome, c.cor })
	end

	pagY[5] = { MH + 20, MH + 20 }

	local c1 = novoCard(5, 1)
	criarSeletor(c1, "Mostrar", OPC_FILTRO, 1, function(cor, nome, idx) filtro = idx - 1; redesenhar() end, true)
	criarToggle(c1, "Ocultar ruas/prédios", function(v) ocultarTerreno = v; redesenhar() end)
	criarToggle(c1, "Ocultar jogadores", function(v) ocultarJogadores = v end)
	criarBotao(c1, "Zoom +", function() mudarZoom(1.4) end)
	criarBotao(c1, "Zoom -", function() mudarZoom(1 / 1.4) end)
	criarBotao(c1, "Ver mapa inteiro", verTudo)
	criarBotao(c1, "Centralizar em mim", centralizar)
	setExplorar = criarBotao(c1, "Explorar mapa inteiro", explorar)
	criarBotao(c1, "Atualizar mapa", function() escanear() end)
	setStatusMapa = criarStatus(c1, "Toque em Atualizar para varrer o mapa")

	local c2 = novoCard(5, 2)
	criarSeletor(c2, "Destino", OPC_DEST, 1, function(cor, nome, idx) gpsCat = idx end, true)
	criarBotao(c2, "GPS: mais perto", gpsMaisPerto)
	criarBotao(c2, "Marcar minha posição", marcarAqui)
	criarBotao(c2, "GPS: ir ao marcador", irAoMarcador)
	criarBotao(c2, "Andar até o destino", andarAteDestino)
	criarBotao(c2, "Parar GPS", pararGps)
	criarToggle(c2, "Rota do farm no mapa", function(v) gpsFarm = v end)
	setStatusGps = criarStatus(c2, "Toque num ponto ou no chão do mapa")

	----------------------------------------------------------
	-- Atualização contínua (só com a aba aberta)
	----------------------------------------------------------
	local dotsJog = {}
	task.spawn(function()
		while ativo do
			task.wait(0.25)
			if PAG.Visible and raiz.Visible then
				if not escaneando and not explorando and (ultScan == 0 or tick() - ultScan > 30) then escanear() end

				local root, hum = meuRoot()
				local cam = workspace.CurrentCamera
				if seguir and root then centro = Vector2.new(root.Position.X, root.Position.Z) end
				redesenhar()

				if root then
					local v = mapaP(root.Position)
					euLbl.Position = UDim2.fromOffset(v.X, v.Y)
					if cam then
						local look = cam.CFrame.LookVector
						euLbl.Rotation = math.deg(math.atan2(look.X, -look.Z))
					end
					euLbl.Visible = true
				else
					euLbl.Visible = false
				end

				-- outros jogadores
				for plr, d in pairs(dotsJog) do
					if not plr.Parent then
						d:Destroy()
						dotsJog[plr] = nil
					end
				end
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= meuJogador then
						local d = dotsJog[plr]
						local r2 = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
						if r2 and not ocultarJogadores then
							if not d then
								d = Instance.new("Frame")
								d.AnchorPoint = Vector2.new(0.5, 0.5)
								d.Size = UDim2.fromOffset(6, 6)
								d.BackgroundColor3 = Color3.new(1, 1, 1)
								d.BorderSizePixel = 0
								d.ZIndex = 6
								d.Parent = camJog
								arredondar(d, 3)
								dotsJog[plr] = d
							end
							local v = mapaP(r2.Position)
							d.Position = UDim2.fromOffset(v.X, v.Y)
							d.Visible = v.X > 0 and v.X < MW and v.Y > 0 and v.Y < MH
						elseif d then
							d.Visible = false
						end
					end
				end

				-- GPS ao vivo: distância e tempo
				if destino and root then
					if not calculando and tick() - rotaT > 6 then atualizarRota() end
					local d = (destino.pos - root.Position).Magnitude
					if d < 6 then
						setStatusGps("Chegou: " .. destino.nome)
					else
						local vel = math.max(hum and hum.WalkSpeed or 16, 4)
						local total = rotaOk and math.max(rotaDist, d) or d
						setStatusGps(destino.nome .. "\n" .. math.floor(d) .. "m (~" .. math.floor(total / vel) .. "s)"
							.. (rotaOk and "" or " | linha reta"))
					end
				end
			end
		end
	end)

	carregar()
	redesenhar()
end
iniciarMapa()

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
-- OTIMIZAR (aba 6): deixa o jogo mais leve. Tudo é reversível:
-- desligar a opção (ou "Restaurar tudo" / descarregar o hub) volta ao original.
------------------------------------------------------------
do
	local function iniciarOtimizar()
		local Lighting = game:GetService("Lighting")
		local Stats = game:GetService("Stats")
		local terreno = workspace:FindFirstChildOfClass("Terrain")
		local okS, renderCfg = pcall(settings)
		renderCfg = okS and renderCfg.Rendering or nil

		local function lerProp(i, p) return i[p] end
		local function gravarProp(i, p, v) i[p] = v end

		local OPCOES = {}
		local ligadas = 0

		-- grava o valor original (uma vez) e aplica o novo
		local function setar(o, inst, prop, valor)
			local ok, atual = pcall(lerProp, inst, prop)
			if not ok or atual == valor then return end
			local t = o.guardado[prop]
			if not t then
				t = setmetatable({}, { __mode = "k" })
				o.guardado[prop] = t
			end
			if t[inst] == nil then t[inst] = atual end
			pcall(gravarProp, inst, prop, valor)
		end

		local function restaurar(o)
			for prop, t in pairs(o.guardado) do
				for inst, val in pairs(t) do pcall(gravarProp, inst, prop, val) end
			end
			o.guardado = {}
		end

		local function novaOpcao(nome, bases, regra, global)
			local o = { nome = nome, bases = bases, regra = regra, global = global,
				guardado = {}, on = false, ger = 0 }
			table.insert(OPCOES, o)
			return o
		end

		-- varre o mapa aos poucos (sem travar o jogo)
		local function varrer(o)
			o.ger = o.ger + 1
			local g = o.ger
			task.spawn(function()
				local n = 0
				for _, base in ipairs(o.bases) do
					for _, inst in ipairs(base:GetDescendants()) do
						if not (ativo and o.on and o.ger == g) then return end
						o.regra(o, inst)
						n = n + 1
						if n % 300 == 0 then task.wait() end
					end
				end
			end)
		end

		-- itens que aparecem depois (o mapa carrega por partes) também são otimizados
		local ouvindo = false
		local function ouvirNovos()
			if ouvindo then return end
			ouvindo = true
			local function novo(inst)
				if ligadas == 0 then return end
				for _, o in ipairs(OPCOES) do
					if o.on and o.regra then o.regra(o, inst) end
				end
			end
			conectar(workspace.DescendantAdded, novo)
			conectar(Lighting.DescendantAdded, novo)
		end

		local function definirOpcao(o, v)
			if v == o.on then return end
			o.on = v
			ligadas = ligadas + (v and 1 or -1)
			if v then
				if o.global then o.global(o) end
				if o.regra then
					ouvirNovos()
					varrer(o)
				end
			else
				o.ger = o.ger + 1 -- cancela a varredura em andamento
				restaurar(o)
			end
		end

		local function ehParte(i) return i:IsA("BasePart") and i.ClassName ~= "Terrain" end

		-- 1) Gráficos mínimos
		local oGraf = novaOpcao("Gráficos mínimos", {}, nil, function(o)
			if renderCfg then setar(o, renderCfg, "QualityLevel", Enum.QualityLevel.Level01) end
		end)

		-- 2) Sem sombras
		local oSombra = novaOpcao("Sem sombras", { workspace }, function(o, i)
			if i:IsA("BasePart") then setar(o, i, "CastShadow", false) end
		end, function(o)
			setar(o, Lighting, "GlobalShadows", false)
		end)

		-- 3) Materiais simples (plástico liso, malhas leves, sem reflexo)
		local oMat = novaOpcao("Materiais simples", { workspace }, function(o, i)
			if ehParte(i) then
				if i.Material ~= Enum.Material.SmoothPlastic then
					setar(o, i, "Material", Enum.Material.SmoothPlastic)
				end
				if i.Reflectance > 0 then setar(o, i, "Reflectance", 0) end
				if i:IsA("MeshPart") then setar(o, i, "RenderFidelity", Enum.RenderFidelity.Performance) end
			end
		end)

		-- 4) Água e grama simples
		local oAgua = novaOpcao("Água e grama simples", {}, nil, function(o)
			if terreno then
				setar(o, terreno, "WaterWaveSize", 0)
				setar(o, terreno, "WaterWaveSpeed", 0)
				setar(o, terreno, "WaterReflectance", 0)
				setar(o, terreno, "Decoration", false)
			end
		end)

		-- 5) Sem efeitos visuais (bloom, blur, raios de sol, nuvens, neblina de atmosfera)
		local oEfeitos = novaOpcao("Sem efeitos visuais", { Lighting, workspace }, function(o, i)
			if i:IsA("PostEffect") or i:IsA("Clouds") then
				setar(o, i, "Enabled", false)
			elseif i:IsA("Atmosphere") then
				setar(o, i, "Density", 0)
				setar(o, i, "Haze", 0)
			end
		end)

		-- 6) Sem partículas e rastros
		local oPart = novaOpcao("Sem partículas", { workspace }, function(o, i)
			if i:IsA("ParticleEmitter") or i:IsA("Trail") or i:IsA("Fire")
				or i:IsA("Smoke") or i:IsA("Sparkles") then
				setar(o, i, "Enabled", false)
			end
		end)

		-- 7) Ocultar decals e texturas (o rosto dos jogadores fica)
		local oDecal = novaOpcao("Ocultar decals", { workspace }, function(o, i)
			if (i:IsA("Decal") or i:IsA("Texture")) and i.Name ~= "face" then
				setar(o, i, "Transparency", 1)
			end
		end)

		-- limite de FPS (precisa do setfpscap do executor)
		local setCap = env.setfpscap or setfpscap
		local fpsLigado, fpsAlvo = false, 60
		local function aplicarFps()
			if setCap then pcall(setCap, fpsLigado and fpsAlvo or 0) end
		end

		local function memoriaMb()
			local ok, m = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
			return ok and m or nil
		end

		----------------------------------------------------------
		-- Cards da aba
		----------------------------------------------------------
		local setters = {}
		local function ligar(card, o)
			table.insert(setters, criarToggle(card, o.nome, function(v) definirOpcao(o, v) end))
		end

		local c1 = novoCard(6, 1)
		ligar(c1, oGraf)
		ligar(c1, oSombra)
		ligar(c1, oMat)
		ligar(c1, oAgua)

		local c2 = novoCard(6, 2)
		ligar(c2, oEfeitos)
		ligar(c2, oPart)
		ligar(c2, oDecal)

		local c3 = novoCard(6, 1)
		local setFpsToggle = criarToggle(c3, "Limitar FPS", function(v) fpsLigado = v; aplicarFps() end)
		criarSlider(c3, "FPS máximo", 20, 240, fpsAlvo, "", function(v)
			fpsAlvo = v
			if fpsLigado then aplicarFps() end -- só mexe no limite se o toggle estiver ligado
		end)
		if not setCap then
			criarStatus(c3, "Seu executor não tem setfpscap")
		end

		local c4 = novoCard(6, 2)
		criarBotao(c4, "Ativar tudo", function()
			for _, s in ipairs(setters) do s(true) end
		end)
		criarBotao(c4, "Restaurar tudo", function()
			for _, s in ipairs(setters) do s(false) end
			setFpsToggle(false)
		end)
		local setInfo
		criarBotao(c4, "Limpar memória", function()
			local antes = memoriaMb()
			local ok = pcall(collectgarbage, "collect")
			task.wait(0.3)
			local depois = memoriaMb()
			if not ok then
				setInfo("Limpeza indisponível neste executor")
			elseif antes and depois then
				setInfo(string.format("RAM: %d -> %d MB", math.floor(antes), math.floor(depois)))
			else
				setInfo("Memória limpa")
			end
		end)
		setInfo = criarStatus(c4, "FPS: --")

		----------------------------------------------------------
		-- FPS / RAM ao vivo (só com a aba aberta)
		----------------------------------------------------------
		local quadros, ultT = 0, tick()
		conectar(RunService.Heartbeat, function()
			if paginas[6].Visible then quadros = quadros + 1 end
		end)
		task.spawn(function()
			while ativo do
				task.wait(0.5)
				local agora = tick()
				if paginas[6].Visible and raiz.Visible then
					local fps = quadros / math.max(agora - ultT, 0.001)
					local m = memoriaMb()
					setInfo(string.format("FPS: %d%s", math.floor(fps + 0.5),
						m and (" | RAM: " .. math.floor(m) .. " MB") or ""))
				end
				quadros, ultT = 0, agora
			end
		end)

		-- ao descarregar o hub, devolve tudo como estava
		table.insert(conexoes, { Disconnect = function()
			for _, o in ipairs(OPCOES) do
				o.on = false
				o.ger = o.ger + 1
				restaurar(o)
			end
			if setCap and fpsLigado then pcall(setCap, 0) end
		end })
	end
	iniciarOtimizar()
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
