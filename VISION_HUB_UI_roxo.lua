-- VISION HUB | só a interface (menu roxo e preto) + botão de abrir/fechar. Sem funções.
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
local MARINHO = Color3.fromRGB(70, 25, 140)    -- roxo escuro
local ACENTO = Color3.fromRGB(150, 70, 255)    -- roxo do menu (toggles, sliders, detalhes)
local PRETO = Color3.fromRGB(6, 4, 10)
local ROXO_FUNDO = Color3.fromRGB(78, 24, 150) -- roxo que "sobe" no fundo do menu
local BORDA = Color3.fromRGB(130, 80, 220)
local TRILHO_OFF = Color3.fromRGB(42, 34, 60)
local TEXTO = Color3.fromRGB(246, 240, 255)
local MUTE = Color3.fromRGB(165, 148, 196)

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

-- Preto em cima descendo, roxo embaixo subindo
local function degradePretoRoxo()
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PRETO),
		ColorSequenceKeypoint.new(0.35, PRETO),
		ColorSequenceKeypoint.new(1, ROXO_FUNDO),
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
-- TELA (menu)
------------------------------------------------------------
local alvoGui = (gethui and gethui()) or playerGui

local gui = Instance.new("ScreenGui")
gui.Name = "VISION_HUB"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = alvoGui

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
degradePretoRoxo().Parent = painel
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
	{ "Roxo escuro", Color3.fromRGB(70, 25, 140) },
	{ "Violeta", Color3.fromRGB(180, 100, 255) },
	{ "Ciano", Color3.fromRGB(0, 220, 255) },
	{ "Verde", Color3.fromRGB(40, 220, 90) },
	{ "Amarelo", Color3.fromRGB(255, 220, 40) },
	{ "Laranja", Color3.fromRGB(255, 140, 30) },
	{ "Vermelho", Color3.fromRGB(235, 40, 50) },
	{ "Rosa", Color3.fromRGB(255, 90, 200) },
	{ "Lilás", Color3.fromRGB(205, 165, 255) },
	{ "Branco", Color3.fromRGB(255, 255, 255) },
}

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
-- CONTEÚDO DAS ABAS (só visual: os botões ainda não fazem nada)
-- Para ligar uma função, é só colocar o código dentro do function() end de cada item.
------------------------------------------------------------
local FORMAS = {
	{ "Cruz", "CRUZ" }, { "Coração", "\u{2665}" }, { "Estrela", "\u{2605}" },
	{ "Bolinha", "\u{25CF}" }, { "Losango", "\u{25C6}" }, { "X", "\u{2716}" },
}
local OPC_CATEGORIAS = {
	{ "Loja", 1 }, { "Lockpick", 2 }, { "Armas", 3 }, { "Roubo", 4 }, { "Emprego", 5 },
}

-- ESP
do
	local c1 = novoCard(1, 1)
	criarToggle(c1, "ESP Esqueleto", function(v) end)
	criarToggle(c1, "ESP Linha", function(v) end)
	criarToggle(c1, "ESP Caixa", function(v) end)
	criarToggle(c1, "ESP Nome", function(v) end)
	criarToggle(c1, "ESP Vida", function(v) end)

	local c2 = novoCard(1, 2)
	criarSeletor(c2, "Cor esqueleto", PALETA, 1, function(c) end, true)
	criarSeletor(c2, "Cor linha", PALETA, 1, function(c) end, true)
	criarSeletor(c2, "Cor caixa", PALETA, 1, function(c) end, true)
	criarSeletor(c2, "Cor nome", PALETA, 10, function(c) end, true)
	criarSlider(c2, "Espessura", 1, 5, 2, "", function(v) end)
	criarSlider(c2, "Distância máx", 100, 3000, 1500, "", function(v) end)
end

-- AIM
do
	local c1 = novoCard(2, 1)
	criarToggle(c1, "Aim FOV", function(v) end)
	criarSlider(c1, "Tamanho FOV", 40, 300, 120, "", function(v) end)
	criarSlider(c1, "Força", 1, 100, 30, "%", function(v) end)
	criarSeletor(c1, "Cor FOV", PALETA, 1, function(c) end, true)

	local c2 = novoCard(2, 2)
	criarToggle(c2, "Mira customizada", function(v) end)
	criarSeletor(c2, "Forma", FORMAS, 1, function(g) end, false)
	criarSlider(c2, "Tamanho mira", 6, 80, 24, "", function(v) end)
	criarSeletor(c2, "Cor mira", PALETA, 2, function(c) end, true)
end

-- FARM
do
	local c1 = novoCard(3, 1)
	criarToggle(c1, "Auto Lixeiro", function(v) end)
	criarSlider(c1, "Lixos por entrega", 1, 10, 10, "", function(v) end)
	criarStatus(c1, "Parado")

	local c2 = novoCard(3, 2)
	criarToggle(c2, "Auto Rouba", function(v) end)
	criarStatus(c2, "Desligado")
	criarBotao(c2, "Ir andando até um carro", function() end)

	local c3 = novoCard(3, 1)
	criarToggle(c3, "Auto Revistar", function(v) end)
	criarSlider(c3, "Distância revista", 4, 30, 12, "", function(v) end)
	criarToggle(c3, "Auto Aceitar Revista", function(v) end)
	criarStatus(c3, "Desligado")

	local c4 = novoCard(3, 2)
	criarToggle(c4, "Anti-AFK", function(v) end)
	criarBotao(c4, "Zerar sacola (0)", function() end)
	criarBotao(c4, "Zerar estatísticas", function() end)
end

-- LOCAIS
do
	local c1 = novoCard(4, 1)
	criarSeletor(c1, "Categoria", OPC_CATEGORIAS, 1, function(i) end, false)
	criarBotao(c1, "Ir andando: mais perto", function() end)
	criarBotao(c1, "Voltar andando", function() end)
	criarToggle(c1, "Mostrar itens (ESP)", function(v) end)
	criarStatus(c1, "Escolha a categoria")

	local c2 = novoCard(4, 2)
	criarBotao(c2, "Parar de andar", function() end)
	criarBotao(c2, "Salvar posição", function() end)
	criarBotao(c2, "Ir andando à posição salva", function() end)
end

selecionar(1)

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
degradePretoRoxo().Parent = botao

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
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	conexoes = {}
	pcall(function() gui:Destroy() end)
	if env.SEVEN_DESCARREGAR == descarregar then env.SEVEN_DESCARREGAR = nil end
end
env.SEVEN_DESCARREGAR = descarregar
