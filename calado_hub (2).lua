-- CALADO HUB | Sintonia RP | Menu preto com degradê roxo
-- Funciona como LocalScript ou via loadstring(game:HttpGet("LINK_RAW"))()
-- Créditos: kikobots | Discord: https://discord.gg/hC9sUpvfB

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")

local meuJogador = Players.LocalPlayer
local playerGui = meuJogador:WaitForChild("PlayerGui")

local DISCORD = "https://discord.gg/hC9sUpvfB"

-- Cores
local ROXO = Color3.fromRGB(168, 85, 247)
local ROXO_ESCURO = Color3.fromRGB(76, 29, 149)
local FUNDO = Color3.fromRGB(12, 12, 14)
local LINHA_BG = Color3.fromRGB(30, 30, 33)
local BORDA = Color3.fromRGB(52, 52, 58)
local TRILHO_OFF = Color3.fromRGB(38, 38, 42)
local TEXTO = Color3.fromRGB(245, 245, 247)
local MUTE = Color3.fromRGB(150, 150, 158)

local TRANSP_PAINEL = 0.08 -- 0 = sólido, 1 = invisível

local function arredondar(obj, raio)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, raio)
	c.Parent = obj
end

local function borda(obj, cor, transp)
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = 1
	s.Transparency = transp or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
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

	UserInputService.InputChanged:Connect(function(input)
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

local gui = Instance.new("ScreenGui")
gui.Name = "CALADO_HUB"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = (gethui and gethui()) or playerGui

-- Camada onde o ESP e o círculo do FOV são desenhados (fica atrás do menu)
local overlay = Instance.new("ScreenGui")
overlay.Name = "CALADO_HUB_OVERLAY"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 0
overlay.Parent = (gethui and gethui()) or playerGui

------------------------------------------------------------
-- PAINEL
------------------------------------------------------------
local painel = Instance.new("Frame")
painel.Size = UDim2.new(0, 640, 0, 360)
painel.Position = UDim2.new(0.5, -320, 0.5, -180)
painel.BackgroundColor3 = Color3.new(1, 1, 1)
painel.BackgroundTransparency = TRANSP_PAINEL
painel.BorderSizePixel = 0
painel.Parent = gui
arredondar(painel, 14)
arrastar(painel, painel)

-- Degradê: preto em cima, roxo escuro embaixo
local grad = Instance.new("UIGradient")
grad.Rotation = 90
grad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, FUNDO),
	ColorSequenceKeypoint.new(0.45, FUNDO),
	ColorSequenceKeypoint.new(1, ROXO_ESCURO),
})
grad.Parent = painel

local titulo = Instance.new("Frame")
titulo.Size = UDim2.new(1, 0, 0, 36)
titulo.BackgroundTransparency = 1
titulo.Parent = painel
arrastar(titulo, painel)
local tt = texto(titulo, "CALADO HUB", 17, ROXO, true)
tt.Position = UDim2.new(0, 14, 0, 0)
tt.Size = UDim2.new(1, -60, 1, 0)

local linhaH = Instance.new("Frame")
linhaH.Size = UDim2.new(1, 0, 0, 1)
linhaH.Position = UDim2.new(0, 0, 0, 36)
linhaH.BackgroundColor3 = BORDA
linhaH.BackgroundTransparency = 0.3
linhaH.BorderSizePixel = 0
linhaH.Parent = painel

local linhaV = Instance.new("Frame")
linhaV.Size = UDim2.new(0, 1, 1, -65)
linhaV.Position = UDim2.new(0, 142, 0, 37)
linhaV.BackgroundColor3 = BORDA
linhaV.BackgroundTransparency = 0.3
linhaV.BorderSizePixel = 0
linhaV.Parent = painel

local lateral = Instance.new("Frame")
lateral.Size = UDim2.new(0, 134, 1, -72)
lateral.Position = UDim2.new(0, 4, 0, 40)
lateral.BackgroundTransparency = 1
lateral.BorderSizePixel = 0
lateral.Parent = painel
arrastar(lateral, painel)

local conteudo = Instance.new("Frame")
conteudo.Size = UDim2.new(1, -162, 1, -74)
conteudo.Position = UDim2.new(0, 152, 0, 42)
conteudo.BackgroundTransparency = 1
conteudo.Parent = painel
arrastar(conteudo, painel)

------------------------------------------------------------
-- RODAPÉ: quem está usando + ADM/staff online
------------------------------------------------------------
local rodape = Instance.new("Frame")
rodape.Size = UDim2.new(1, -16, 0, 24)
rodape.Position = UDim2.new(0, 8, 1, -30)
rodape.BackgroundColor3 = Color3.new(0, 0, 0)
rodape.BackgroundTransparency = 0.25
rodape.BorderSizePixel = 0
rodape.Parent = painel
arredondar(rodape, 8)
borda(rodape, ROXO, 0.5)
arrastar(rodape, painel)

local rodapeUsuario = texto(rodape, "👤 " .. meuJogador.DisplayName .. " (@" .. meuJogador.Name .. ")", 11, ROXO, true)
rodapeUsuario.Position = UDim2.new(0, 10, 0, 0)
rodapeUsuario.Size = UDim2.new(0.45, -10, 1, 0)
rodapeUsuario.TextTruncate = Enum.TextTruncate.AtEnd

local rodapeStaff = texto(rodape, "Verificando ADM...", 11, MUTE, true)
rodapeStaff.Position = UDim2.new(0.45, 0, 0, 0)
rodapeStaff.Size = UDim2.new(0.55, -10, 1, 0)
rodapeStaff.TextXAlignment = Enum.TextXAlignment.Right
rodapeStaff.TextTruncate = Enum.TextTruncate.AtEnd

do
	-- grupos onde o cargo de staff é procurado (grupo dono do jogo + grupo do Sintonia)
	local GRUPOS_STAFF = { 999591631 }
	if game.CreatorType == Enum.CreatorType.Group then
		table.insert(GRUPOS_STAFF, game.CreatorId)
	end
	local PAL_STAFF = { "adm", "staff", "moderador", "dono", "owner", "ceo", "dev", "helper",
		"suporte", "founder", "fundador", "diretor", "gerente", "coordenador" }

	local function ehNomeStaff(nome)
		local low = string.lower(nome or "")
		if low == "mod" then return true end
		for _, p in ipairs(PAL_STAFF) do
			if string.find(low, "%f[%a]" .. p) then return true end
		end
		return false
	end

	local papelCache = {} -- [UserId] = cargo de staff (string) ou false
	local function buscarPapel(p)
		if papelCache[p.UserId] ~= nil then return end
		papelCache[p.UserId] = false
		task.spawn(function()
			for _, gid in ipairs(GRUPOS_STAFF) do
				local ok, papel = pcall(function() return p:GetRoleInGroup(gid) end)
				if ok and papel and papel ~= "Guest" and ehNomeStaff(papel) then
					papelCache[p.UserId] = papel
					return
				end
			end
		end)
	end

	local function atributoStaff(p)
		for _, k in ipairs({ "Staff", "Admin", "ADM", "IsAdmin", "IsStaff" }) do
			if p:GetAttribute(k) then return true end
		end
		return false
	end

	local VERDE = Color3.fromRGB(74, 222, 128)
	local ALERTA = Color3.fromRGB(250, 204, 21)

	local function atualizarStaff()
		local achados = {}
		if game.CreatorType == Enum.CreatorType.User then
			papelCache[game.CreatorId] = papelCache[game.CreatorId] or "dono"
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= meuJogador then
				buscarPapel(p)
				local staff = papelCache[p.UserId]
					or (p.Team and ehNomeStaff(p.Team.Name))
					or atributoStaff(p)
				if staff then table.insert(achados, p.DisplayName) end
			end
		end
		if #achados == 0 then
			rodapeStaff.Text = "● Staff online: 0"
			rodapeStaff.TextColor3 = VERDE
		else
			rodapeStaff.Text = "▲ Staff online: " .. #achados .. " (" .. table.concat(achados, ", ") .. ")"
			rodapeStaff.TextColor3 = ALERTA
		end
	end

	task.spawn(function()
		while true do
			pcall(atualizarStaff)
			task.wait(4)
		end
	end)
end

------------------------------------------------------------
-- BOTÃO MINIMIZAR (recolhe o painel até sobrar só a barra do título)
------------------------------------------------------------
do
	local ALTURA_TITULO = 36
	local ALTURA_CHEIA = 360
	local minimizado = false

	local btnMin = Instance.new("TextButton")
	btnMin.Size = UDim2.new(0, 28, 0, 24)
	btnMin.Position = UDim2.new(1, -38, 0, 6)
	btnMin.BackgroundColor3 = ROXO_ESCURO
	btnMin.BackgroundTransparency = 0.2
	btnMin.BorderSizePixel = 0
	btnMin.Text = "—"
	btnMin.TextSize = 16
	btnMin.TextColor3 = TEXTO
	btnMin.Font = Enum.Font.GothamBold
	btnMin.AutoButtonColor = true
	btnMin.ZIndex = 5
	btnMin.Parent = painel
	arredondar(btnMin, 6)
	borda(btnMin, ROXO, 0.4)

	btnMin.MouseButton1Click:Connect(function()
		minimizado = not minimizado
		btnMin.Text = minimizado and "+" or "—"
		-- esconde o conteúdo antes de encolher (e só mostra de volta depois de abrir)
		if minimizado then
			lateral.Visible, conteudo.Visible = false, false
			rodape.Visible, linhaV.Visible, linhaH.Visible = false, false, false
		end
		local tw = TweenService:Create(painel, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Size = UDim2.new(0, 640, 0, minimizado and ALTURA_TITULO or ALTURA_CHEIA),
		})
		tw:Play()
		if not minimizado then
			tw.Completed:Connect(function()
				if not minimizado then
					lateral.Visible, conteudo.Visible = true, true
					rodape.Visible, linhaV.Visible, linhaH.Visible = true, true, true
				end
			end)
		end
	end)
end

------------------------------------------------------------
-- ABAS (cada página tem título, uma linha de status e uma lista com rolagem)
------------------------------------------------------------
local nomes = { "ESP", "AIM", "MISSÕES", "EMPREGOS", "PERSONALIZAÇÃO", "CRÉDITOS" }
local subtitulos = {
	"Mostra os outros jogadores pelas paredes",
	"Mira que gruda de leve dentro do FOV",
	"Sintonia RP: farm automático",
	"Lixeiro: abre o painel e pega o emprego sozinho",
	"Mira e céu personalizados",
	"Script feito por kikobots",
}
local abas, paginas, listas, subs = {}, {}, {}, {}

local function selecionar(i)
	for j, aba in ipairs(abas) do
		local on = (i == j)
		aba.frame.BackgroundTransparency = on and 0 or 1
		aba.barra.Visible = on
		aba.label.TextColor3 = on and TEXTO or MUTE
		paginas[j].Visible = on
	end
end

for i, nome in ipairs(nomes) do
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -8, 0, 30)
	f.Position = UDim2.new(0, 4, 0, (i - 1) * 34)
	f.BackgroundColor3 = LINHA_BG
	f.BorderSizePixel = 0
	f.Parent = lateral
	arredondar(f, 8)
	borda(f, BORDA, 0.2)

	local barra = Instance.new("Frame")
	barra.Size = UDim2.new(0, 3, 1, -12)
	barra.Position = UDim2.new(0, 0, 0, 6)
	barra.BackgroundColor3 = ROXO
	barra.BorderSizePixel = 0
	barra.Parent = f

	local l = texto(f, nome, 11, MUTE, true)
	l.Position = UDim2.new(0, 14, 0, 0)
	l.Size = UDim2.new(1, -14, 1, 0)

	abas[i] = { frame = f, barra = barra, label = l }

	local pag = Instance.new("Frame")
	pag.Size = UDim2.new(1, 0, 1, 0)
	pag.BackgroundTransparency = 1
	pag.Visible = false
	pag.Parent = conteudo
	paginas[i] = pag

	local h = texto(pag, nome, 17, TEXTO, true)
	h.Size = UDim2.new(1, 0, 0, 20)

	local sub = texto(pag, subtitulos[i], 11, MUTE, false)
	sub.Position = UDim2.new(0, 0, 0, 20)
	sub.Size = UDim2.new(1, 0, 0, 16)
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	subs[i] = sub

	local lista = Instance.new("ScrollingFrame")
	lista.Position = UDim2.new(0, 0, 0, 42)
	lista.Size = UDim2.new(1, 0, 1, -42)
	lista.BackgroundTransparency = 1
	lista.BorderSizePixel = 0
	lista.ScrollBarThickness = 3
	lista.ScrollBarImageColor3 = ROXO
	lista.ScrollingDirection = Enum.ScrollingDirection.Y
	lista.CanvasSize = UDim2.new(0, 0, 0, 0)
	lista.Parent = pag
	listas[i] = lista

	-- toque troca a aba; arrastar a aba move o painel
	arrastar(f, painel, function() selecionar(i) end)
end
selecionar(1)

-- Escreve uma mensagem na linha de status da aba i
local function status(i, msg)
	if subs[i] then subs[i].Text = msg end
end

------------------------------------------------------------
-- COMPONENTES
------------------------------------------------------------
-- Aumenta a área rolável da lista conforme entram linhas
local function registrar(pai, y)
	if pai:IsA("ScrollingFrame") then
		pai.CanvasSize = UDim2.new(0, 0, 0, math.max(pai.CanvasSize.Y.Offset, y + 36))
	end
end

local function novaLinha2(pai, y)
	local linha = Instance.new("Frame")
	linha.Size = UDim2.new(1, 0, 0, 32)
	linha.Position = UDim2.new(0, 0, 0, y)
	linha.BackgroundColor3 = LINHA_BG
	linha.BorderSizePixel = 0
	linha.Parent = pai
	arredondar(linha, 8)
	borda(linha, BORDA, 0.1)
	registrar(pai, y)
	return linha
end

-- Chave liga/desliga
local function criarToggle(pai, nome, y, aoMudar)
	local linha = novaLinha2(pai, y)

	local l = texto(linha, nome, 13, TEXTO, true)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.Size = UDim2.new(1, -70, 1, 0)
	l.TextTruncate = Enum.TextTruncate.AtEnd

	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.new(0, 38, 0, 20)
	trilho.Position = UDim2.new(1, -48, 0.5, -10)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = linha
	arredondar(trilho, 10)
	borda(trilho, BORDA, 0)

	local bolinha = Instance.new("Frame")
	bolinha.Size = UDim2.new(0, 14, 0, 14)
	bolinha.Position = UDim2.new(0, 3, 0.5, -7)
	bolinha.BackgroundColor3 = MUTE
	bolinha.BorderSizePixel = 0
	bolinha.Parent = trilho
	arredondar(bolinha, 7)

	local clique = Instance.new("TextButton")
	clique.Size = UDim2.new(1, 0, 1, 0)
	clique.BackgroundTransparency = 1
	clique.Text = ""
	clique.Parent = linha

	local ligado = false
	local function definir(v)
		ligado = v
		local info = TweenInfo.new(0.15)
		TweenService:Create(trilho, info, {
			BackgroundColor3 = ligado and ROXO or TRILHO_OFF
		}):Play()
		TweenService:Create(bolinha, info, {
			Position = ligado and UDim2.new(0, 21, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
			BackgroundColor3 = ligado and Color3.new(1, 1, 1) or MUTE
		}):Play()
		if aoMudar then aoMudar(ligado) end
	end
	clique.MouseButton1Click:Connect(function() definir(not ligado) end)

	return linha, definir
end

-- Botão de toque (nome à esquerda, dica à direita, como "tap to interact")
local function criarBotao(pai, nome, y, dica, aoClicar)
	local linha = novaLinha2(pai, y)

	local l = texto(linha, nome, 13, TEXTO, true)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.Size = UDim2.new(1, -96, 1, 0)
	l.TextTruncate = Enum.TextTruncate.AtEnd

	local d = texto(linha, dica or "", 11, MUTE, false)
	d.Position = UDim2.new(1, -84, 0, 0)
	d.Size = UDim2.new(0, 72, 1, 0)
	d.TextXAlignment = Enum.TextXAlignment.Right

	if aoClicar then
		local clique = Instance.new("TextButton")
		clique.Size = UDim2.new(1, 0, 1, 0)
		clique.BackgroundTransparency = 1
		clique.Text = ""
		clique.Parent = linha
		clique.MouseButton1Click:Connect(function() aoClicar(d) end)
	end

	return linha, d
end

-- Slider (ajuste de valor)
local function criarSlider(pai, nome, y, minimo, maximo, inicial, sufixo, aoMudar)
	local linha = novaLinha2(pai, y)

	local l = texto(linha, nome, 13, TEXTO, true)
	l.Position = UDim2.new(0, 12, 0, 0)
	l.Size = UDim2.new(0, 92, 1, 0)

	local valor = texto(linha, "", 12, MUTE, false)
	valor.Position = UDim2.new(1, -52, 0, 0)
	valor.Size = UDim2.new(0, 44, 1, 0)
	valor.TextXAlignment = Enum.TextXAlignment.Right

	local area = Instance.new("Frame")
	area.Position = UDim2.new(0, 108, 0, 0)
	area.Size = UDim2.new(1, -168, 1, 0)
	area.BackgroundTransparency = 1
	area.Active = true
	area.Parent = linha

	local trilho = Instance.new("Frame")
	trilho.Size = UDim2.new(1, 0, 0, 6)
	trilho.Position = UDim2.new(0, 0, 0.5, -3)
	trilho.BackgroundColor3 = TRILHO_OFF
	trilho.BorderSizePixel = 0
	trilho.Parent = area
	arredondar(trilho, 3)

	local preench = Instance.new("Frame")
	preench.BackgroundColor3 = ROXO
	preench.BorderSizePixel = 0
	preench.Size = UDim2.new(0, 0, 1, 0)
	preench.Parent = trilho
	arredondar(preench, 3)

	local bola = Instance.new("Frame")
	bola.Size = UDim2.new(0, 12, 0, 12)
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

	UserInputService.InputChanged:Connect(function(input)
		if usando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			pelaPosicao(input.Position.X)
		end
	end)

	return linha
end

------------------------------------------------------------
-- ESTADO
------------------------------------------------------------
local espEsqueleto, espCaixa, espLinha = false, false, false
local aimAtivo = false
local fovRaio = 120   -- pixels
local aimForca = 30   -- 1 a 100 (quanto maior, mais gruda)
local matarAtivo = false
local matarDist = 60  -- studs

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

-- Círculo do FOV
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
	s.Color = ROXO
	s.Thickness = 1.5
	s.Parent = fovCirculo
end

local objetos = {}

local function criarObjetos(plr)
	if plr == meuJogador or objetos[plr] then return end
	local pasta = Instance.new("Folder")
	pasta.Name = plr.Name
	pasta.Parent = overlay

	local o = { pasta = pasta, ossos = {} }
	for i = 1, 14 do
		o.ossos[i] = novaLinha(pasta, ROXO) -- esqueleto roxo
	end
	o.tracer = novaLinha(pasta, ROXO)

	local caixa = Instance.new("Frame")
	caixa.BackgroundTransparency = 1
	caixa.BorderSizePixel = 0
	caixa.Visible = false
	caixa.Parent = pasta
	local st = Instance.new("UIStroke")
	st.Color = ROXO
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
	fill.BackgroundColor3 = ROXO -- barra de vida roxa
	fill.BorderSizePixel = 0
	fill.Visible = false
	fill.Parent = pasta
	o.vidaFill = fill

	local vt = Instance.new("TextLabel")
	vt.BackgroundTransparency = 1
	vt.Size = UDim2.fromOffset(60, 12)
	vt.TextSize = 11
	vt.Font = Enum.Font.GothamBold
	vt.TextColor3 = ROXO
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
Players.PlayerAdded:Connect(criarObjetos)
Players.PlayerRemoving:Connect(removerObjetos)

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

RunService:BindToRenderStep("CALADO_HUB_LOOP", Enum.RenderPriority.Camera.Value + 1, function()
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
-- MOTOR DE AUTOMAÇÃO (Sintonia RP)
-- Procura ProximityPrompts pelo texto/nome, vai até eles e ativa.
-- Precisa de um executor com fireproximityprompt.
------------------------------------------------------------
local copiar = setclipboard or toclipboard

local function raiz()
	local c = meuJogador.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function textoDe(prompt)
	local partes = { prompt.ActionText or "", prompt.ObjectText or "", prompt.Name }
	local p = prompt.Parent
	for _ = 1, 4 do
		if not p or p == workspace then break end
		table.insert(partes, p.Name)
		p = p.Parent
	end
	return string.lower(table.concat(partes, " "))
end

local function nomeDe(prompt)
	local n = prompt.ObjectText
	if not n or n == "" then n = prompt.ActionText end
	if not n or n == "" then n = prompt.Parent and prompt.Parent.Name or "?" end
	return n
end

local function posicaoDe(prompt)
	local p = prompt.Parent
	if not p then return nil end
	if p:IsA("BasePart") then return p.Position end
	if p:IsA("Attachment") then return p.WorldPosition end
	if p:IsA("Model") then return p:GetPivot().Position end
	local parte = p:FindFirstChildWhichIsA("BasePart", true)
	return parte and parte.Position
end

local function acharPrompts(palavras)
	local achados = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled then
			local t = textoDe(d)
			for _, p in ipairs(palavras) do
				if string.find(t, p, 1, true) then
					table.insert(achados, d)
					break
				end
			end
		end
	end
	return achados
end

-- Anda (sem teleportar) até a posição, seguindo um caminho. true se chegou perto.
local function andarAte(pos, tolerancia, limite)
	local c = meuJogador.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local r = raiz()
	if not (hum and r) then return false end
	tolerancia = tolerancia or 6
	limite = limite or 60 -- segundos

	local pontos
	local path = PathfindingService:CreatePath({ AgentCanJump = true })
	local ok = pcall(function() path:ComputeAsync(r.Position, pos) end)
	if ok and path.Status == Enum.PathStatus.Success then
		pontos = path:GetWaypoints()
	else
		pontos = { { Position = pos, Action = Enum.PathWaypointAction.Walk } }
	end

	local inicio = os.clock()
	for _, wp in ipairs(pontos) do
		if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
		hum:MoveTo(wp.Position)
		local t0 = os.clock()
		while true do
			r = raiz()
			if not r or hum.Health <= 0 then return false end
			if (r.Position - pos).Magnitude <= tolerancia then return true end
			if (Vector3.new(r.Position.X, 0, r.Position.Z)
				- Vector3.new(wp.Position.X, 0, wp.Position.Z)).Magnitude < 3 then break end
			if os.clock() - t0 > 4 then hum.Jump = true break end
			if os.clock() - inicio > limite then return false end
			task.wait(0.1)
		end
	end
	r = raiz()
	return r ~= nil and (r.Position - pos).Magnitude <= tolerancia + 4
end

-- Vai ANDANDO até o prompt e ativa. Retorna true se conseguiu.
local function usar(prompt)
	local pos = posicaoDe(prompt)
	if not (pos and fireproximityprompt) then return false end
	local alcance = math.max((prompt.MaxActivationDistance or 10) - 2, 3)
	local r = raiz()
	if r and (r.Position - pos).Magnitude > 500 then return false end -- longe demais pra ir andando
	if r and (r.Position - pos).Magnitude > alcance then
		if not andarAte(pos, alcance) then return false end
	end
	task.wait(0.3)
	pcall(function()
		local hold = prompt.HoldDuration
		if hold and hold > 0 then
			prompt:InputHoldBegin()
			task.wait(hold + 0.1)
			prompt:InputHoldEnd()
		else
			fireproximityprompt(prompt)
		end
	end)
	return true
end

-- Cria um farm automático: pega o emprego, depois ANDA até cada ponto (do mais perto ao mais longe)
local function criarAuto(aba, rotulo, palavras, espera, empregoPalavras)
	local id = 0

	local function maisPerto(lista)
		local r = raiz()
		if r then
			table.sort(lista, function(a, b)
				local pa, pb = posicaoDe(a), posicaoDe(b)
				if not pa then return false end
				if not pb then return true end
				return (pa - r.Position).Magnitude < (pb - r.Position).Magnitude
			end)
		end
		return lista
	end

	local function pegarEmprego()
		if not empregoPalavras then return end
		local ach = maisPerto(acharPrompts(empregoPalavras))
		if #ach == 0 then
			status(aba, rotulo .. ": NPC do emprego não achado")
			return
		end
		status(aba, rotulo .. ": indo pegar o emprego...")
		if usar(ach[1]) then
			status(aba, rotulo .. ": emprego pego")
			task.wait(2)
		else
			status(aba, rotulo .. ": não cheguei no NPC")
		end
	end

	return function(ligado)
		id += 1
		local meu = id
		if not ligado then
			status(aba, subtitulos[aba])
			return
		end
		if not fireproximityprompt then
			status(aba, "Seu executor não tem fireproximityprompt")
			return
		end
		task.spawn(function()
			pegarEmprego()
			while meu == id do
				local lista = acharPrompts(palavras)
				if #lista == 0 then
					status(aba, rotulo .. ": nenhum ponto achado")
					task.wait(2)
					if meu == id then pegarEmprego() end
				else
					maisPerto(lista)
					status(aba, rotulo .. ": " .. #lista .. " ponto(s)")
					for _, pr in ipairs(lista) do
						if meu ~= id then break end
						usar(pr)
						task.wait(espera)
					end
				end
			end
		end)
	end
end

-- Copia para a área de transferência todos os prompts do mapa (ajuda a calibrar)
local function escanear()
	local linhas, n = {}, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			n += 1
			if n <= 150 then
				table.insert(linhas, string.format("%s | %s | %s", d.ActionText, d.ObjectText, d:GetFullName()))
			end
		end
	end
	local txt = table.concat(linhas, "\n")
	if copiar then
		pcall(copiar, txt)
		status(3, n .. " pontos copiados (cole no chat)")
	else
		print(txt)
		status(3, n .. " pontos no console (F9)")
	end
end

-- Auto revistar quando alguém morre perto de você (ou por você)
local revistarAtivo = false
local PALAVRAS_REVISTAR = { "revist", "frisk", "search", "vasculh" }

local function observar(plr)
	if plr == meuJogador then return end
	local function ligarChar(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		hum.Died:Connect(function()
			if not revistarAtivo then return end
			local r = raiz()
			local alvo = char:FindFirstChild("HumanoidRootPart")
			if not (r and alvo) then return end
			local corpo = alvo.Position
			local tag = hum:FindFirstChild("creator")
			local fuiEu = tag and tag.Value == meuJogador
			if not (fuiEu or (corpo - r.Position).Magnitude <= 40) then return end

			task.wait(0.4)
			local melhor, dist = nil, 30
			for _, pr in ipairs(acharPrompts(PALAVRAS_REVISTAR)) do
				local pos = posicaoDe(pr)
				if pos and (pos - corpo).Magnitude < dist then
					dist = (pos - corpo).Magnitude
					melhor = pr
				end
			end
			if melhor and usar(melhor) then
				status(2, "Revistou " .. plr.Name)
			else
				status(2, "Revistar: nada perto do corpo")
			end
		end)
	end
	plr.CharacterAdded:Connect(ligarChar)
	if plr.Character then task.spawn(ligarChar, plr.Character) end
end

for _, plr in ipairs(Players:GetPlayers()) do observar(plr) end
Players.PlayerAdded:Connect(observar)

-- Auto Matar: com uma arma na mão, mira e atira em quem chega perto
local function armaEquipada()
	local c = meuJogador.Character
	return c and c:FindFirstChildOfClass("Tool")
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- vê se dá pra enxergar o alvo (ignora vidro/partes sem colisão)
local function visivel(origem, destino, ch)
	local ign = { meuJogador.Character }
	for _ = 1, 5 do
		rayParams.FilterDescendantsInstances = ign
		local hit = workspace:Raycast(origem, destino - origem, rayParams)
		if not hit or hit.Instance:IsDescendantOf(ch) then return true end
		if hit.Instance.CanCollide == false or hit.Instance.Transparency > 0.9 then
			table.insert(ign, hit.Instance)
		else
			return false
		end
	end
	return false
end

-- clica num botão de tela (dispara os eventos do botão)
local function clicarGui(b)
	if not b then return false end
	local feito = false
	if firesignal then
		for _, nome in ipairs({ "MouseButton1Down", "MouseButton1Click", "MouseButton1Up", "Activated" }) do
			local ok = pcall(function() firesignal(b[nome]) end)
			feito = feito or ok
		end
	end
	if not feito and getconnections then
		for _, nome in ipairs({ "MouseButton1Click", "Activated" }) do
			pcall(function()
				for _, c in ipairs(getconnections(b[nome])) do c:Fire() end
			end)
			feito = true
		end
	end
	return feito
end

-- procura um botão de tiro na tela (cache de 3s)
local btnTiro, btnTiroT = nil, 0
local function acharBotaoTiro()
	if os.clock() - btnTiroT < 3 then return btnTiro end
	btnTiroT = os.clock()
	btnTiro = nil
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and not d:IsDescendantOf(gui) then
			local t = string.lower((d:IsA("TextButton") and d.Text or "") .. " " .. d.Name)
			if string.find(t, "atirar", 1, true) or string.find(t, "shoot", 1, true)
				or string.find(t, "fire", 1, true) or string.find(t, "disparar", 1, true)
				or string.find(t, "tiro", 1, true) then
				btnTiro = d
				break
			end
		end
	end
	return btnTiro
end

local function combina2(txt, palavras)
	for _, p in ipairs(palavras) do
		if string.find(txt, p, 1, true) then return true end
	end
	return false
end

-- Aprender tiro: grava o evento que o jogo manda quando VOCÊ atira uma vez com a arma
local gravando, gravados, ganchoOk = false, {}, false
local tiroModelo = nil
local PALAVRAS_TIRO = { "shoot", "fire", "gun", "bullet", "shot", "hit", "damage", "atirar", "tiro", "weapon", "arma" }

local function instalarGancho()
	if ganchoOk then return true end
	if not (hookmetamethod and getnamecallmethod) then return false end
	local antigo
	local function gancho(self, ...)
		if gravando then
			local m = getnamecallmethod()
			if (m == "FireServer" or m == "InvokeServer") and typeof(self) == "Instance" then
				table.insert(gravados, { remote = self, metodo = m, args = table.pack(...) })
			end
		end
		return antigo(self, ...)
	end
	antigo = hookmetamethod(game, "__namecall", newcclosure and newcclosure(gancho) or gancho)
	ganchoOk = true
	return true
end

local function aprenderTiro(aoTerminar)
	if not instalarGancho() then
		aoTerminar("Seu executor não suporta aprender tiro")
		return
	end
	gravados = {}
	gravando = true
	task.delay(6, function()
		gravando = false
		local arma = armaEquipada()
		local melhor
		for _, g in ipairs(gravados) do
			local nome = string.lower(g.remote:GetFullName())
			local ehTiro = (arma and g.remote:IsDescendantOf(arma)) or combina2(nome, PALAVRAS_TIRO)
			if ehTiro then melhor = g end
		end
		if not melhor then
			for _, g in ipairs(gravados) do
				for i = 1, g.args.n do
					local t = typeof(g.args[i])
					if t == "Vector3" or t == "CFrame" then melhor = g end
				end
			end
		end
		if melhor then
			tiroModelo = melhor
			aoTerminar("Tiro aprendido: " .. melhor.remote.Name .. " (" .. melhor.args.n .. " args)")
		else
			aoTerminar("Não vi nenhum tiro. Tente de novo atirando na hora")
		end
	end)
end

-- monta os argumentos do tiro gravado trocando o alvo pelo inimigo atual
local function montarArgs(m, ch, head)
	local r = raiz()
	local cam = workspace.CurrentCamera
	local meuPos = r and r.Position or Vector3.zero
	local out = table.pack(table.unpack(m.args, 1, m.args.n))
	local hum = ch:FindFirstChildOfClass("Humanoid")
	for i = 1, out.n do
		local v = out[i]
		local tv = typeof(v)
		if tv == "Vector3" then
			if v.Magnitude <= 1.5 then
				out[i] = (head.Position - cam.CFrame.Position).Unit
			elseif (v - meuPos).Magnitude > 12 then
				out[i] = head.Position
			end
		elseif tv == "CFrame" then
			if (v.Position - meuPos).Magnitude <= 12 then
				out[i] = CFrame.lookAt(v.Position, head.Position)
			else
				out[i] = CFrame.new(head.Position)
			end
		elseif tv == "Instance" then
			if v:IsA("Humanoid") then
				out[i] = hum
			elseif v:IsA("BasePart") and not v:IsDescendantOf(meuJogador.Character) then
				out[i] = head
			elseif v:IsA("Model") and v:FindFirstChildOfClass("Humanoid") and v ~= meuJogador.Character then
				out[i] = ch
			end
		end
	end
	return out
end

local ultimoTiro = 0
local function dispararModelo(ch, head)
	local m = tiroModelo
	if not (m and m.remote and m.remote.Parent) then return false end
	if os.clock() - ultimoTiro < 0.15 then return true end
	ultimoTiro = os.clock()
	local args = montarArgs(m, ch, head)
	task.spawn(function()
		pcall(function()
			if m.metodo == "FireServer" then
				m.remote:FireServer(table.unpack(args, 1, args.n))
			else
				m.remote:InvokeServer(table.unpack(args, 1, args.n))
			end
		end)
	end)
	return true
end

local function atirar(arma, ch, head)
	-- 1) tiro aprendido (se você usou "Aprender tiro")
	if tiroModelo and ch and head and dispararModelo(ch, head) then return end
	-- 2) disparo normal da ferramenta + botão de tiro da tela + clique
	pcall(function() arma:Activate() end)
	local b = acharBotaoTiro()
	if b and b.Parent then clicarGui(b) end
	if mouse1click and not painel.Visible then pcall(mouse1click) end
end

local ultimaMsg = ""
local function msgMatar(m)
	if m ~= ultimaMsg then
		ultimaMsg = m
		status(2, m)
	end
end

task.spawn(function()
	while true do
		task.wait(0.12)
		if matarAtivo then
			local r, arma, cam = raiz(), armaEquipada(), workspace.CurrentCamera
			if not arma then
				msgMatar("Auto Matar: equipe uma arma")
			elseif r and cam then
				local alvoHead, alvoNome, alvoChar, melhor = nil, nil, nil, matarDist
				for _, plr in ipairs(Players:GetPlayers()) do
					local ch = plr ~= meuJogador and plr.Character
					local hum = ch and ch:FindFirstChildOfClass("Humanoid")
					local head = ch and ch:FindFirstChild("Head")
					local rr = ch and ch:FindFirstChild("HumanoidRootPart")
					if hum and head and rr and hum.Health > 0 then
						local d = (rr.Position - r.Position).Magnitude
						if d <= melhor and visivel(cam.CFrame.Position, head.Position, ch) then
							melhor = d
							alvoHead = head
							alvoNome = plr.Name
							alvoChar = ch
						end
					end
				end
				if alvoHead then
					msgMatar("Auto Matar: " .. alvoNome .. " a " .. math.floor(melhor) .. "m")
					cam.CFrame = CFrame.new(cam.CFrame.Position, alvoHead.Position)
					atirar(arma, alvoChar, alvoHead)
				else
					msgMatar("Auto Matar: ligado (" .. arma.Name .. "), sem alvo")
				end
			end
		end
	end
end)

local setAuto = {} -- setAuto.roubar(true/false) etc., preenchido na aba MISSÕES

------------------------------------------------------------
-- BOTÕES DAS ABAS
------------------------------------------------------------
-- 1) ESP
criarToggle(listas[1], "ESP Esqueleto", 0, function(v) espEsqueleto = v end)
criarToggle(listas[1], "ESP Caixa + Vida", 36, function(v) espCaixa = v end)
criarToggle(listas[1], "ESP Linha", 72, function(v) espLinha = v end)

-- 2) AIM
criarToggle(listas[2], "Aim FOV", 0, function(v) aimAtivo = v end)
criarSlider(listas[2], "Tamanho FOV", 36, 40, 300, fovRaio, "", function(v) fovRaio = v end)
criarSlider(listas[2], "Força", 72, 1, 100, aimForca, "%", function(v) aimForca = v end)
criarToggle(listas[2], "Auto Revistar (ao matar)", 108, function(v)
	revistarAtivo = v
	status(2, v and "Revistar: ligado" or subtitulos[2])
end)
criarToggle(listas[2], "Auto Matar (com arma)", 144, function(v)
	matarAtivo = v
	status(2, v and "Auto Matar: segure uma arma" or subtitulos[2])
end)
criarSlider(listas[2], "Distância", 180, 20, 150, matarDist, "", function(v) matarDist = v end)
criarBotao(listas[2], "Aprender tiro (atire 1x)", 252, "6s", function(d)
	status(2, "Atire UMA vez com a arma agora (6s)...")
	aprenderTiro(function(msg) status(2, msg) end)
end)
criarBotao(listas[2], "Escanear arma (copiar)", 216, "copiar", function()
	local linhas = {}
	local arma = armaEquipada()
	if arma then
		table.insert(linhas, "ARMA: " .. arma.Name .. " | " .. arma:GetFullName())
		for _, d in ipairs(arma:GetDescendants()) do
			table.insert(linhas, "  " .. d.ClassName .. " | " .. d.Name)
		end
		for k, v in pairs(arma:GetAttributes()) do
			table.insert(linhas, "  attr " .. tostring(k) .. " = " .. tostring(v))
		end
	else
		table.insert(linhas, "SEM ARMA NA MAO")
	end
	table.insert(linhas, "BOTOES VISIVEIS NA TELA:")
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and d.Visible and not d:IsDescendantOf(gui) then
			table.insert(linhas, "  " .. d.ClassName .. " | " .. (d:IsA("TextButton") and d.Text or "") .. " | " .. d:GetFullName())
		end
	end
	local txt = table.concat(linhas, "\n")
	if copiar then
		pcall(copiar, txt)
		status(2, "Arma/botões copiados (cole no chat)")
	else
		print(txt)
		status(2, "Arma/botões no console (F9)")
	end
end)

-- 3) MISSÕES
local _
_, setAuto.lixeiro = criarToggle(listas[3], "Auto Lixeiro", 0,
	criarAuto(3, "Lixeiro", { "lixo", "lixeira", "trash", "garbage", "coleta" }, 1,
		{ "lixeiro", "garbage", "sanitation", "coletor" }))
_, setAuto.roubar = criarToggle(listas[3], "Auto Roubar", 36,
	criarAuto(3, "Roubar", { "roubar", "roubo", "assalt", "steal", "cofre", "joia" }, 1.5,
		{ "ladr", "thief", "criminos" }))
_, setAuto.entrega = criarToggle(listas[3], "Auto Entrega", 72,
	criarAuto(3, "Entrega", { "entreg", "deliver", "encomenda", "pizza", "pacote" }, 1,
		{ "entregador", "delivery", "motoboy" }))
_, setAuto.pescar = criarToggle(listas[3], "Auto Pescar", 108,
	criarAuto(3, "Pescar", { "pesc", "fish", "vara" }, 2,
		{ "pescador", "fisherman" }))
_, setAuto.sucata = criarToggle(listas[3], "Auto Sucata (peças)", 144,
	criarAuto(3, "Sucata", { "sucata", "scrap", "peça", "peca" }, 1,
		{ "sucateiro", "scrap", "mecanic" }))
criarBotao(listas[3], "Escanear pontos", 180, "copiar", function() escanear() end)
_, setAuto.interagir = criarToggle(listas[3], "Auto Interagir (ponto mais perto)", 216,
	criarAuto(3, "Interagir", { "" }, 1.5))

-- 4) EMPREGOS (só Lixeiro): acha o painel/NPC de emprego, abre, escolhe Lixeiro e confirma
do
	local PAL_LIXEIRO = { "lixeiro", "lixo", "garbage", "coletor", "sanit" }
	local PAL_PAINEL = { "emprego", "job", "trabalh", "contrat" }
	local PAL_CONFIRMAR = { "pegar", "aceitar", "contrat", "confirm", "selecion", "equip", "assumir", "trabalhar" }

	local function temPalavra(txt, lista)
		local low = string.lower(txt or "")
		for _, p in ipairs(lista) do
			if string.find(low, p, 1, true) then return true end
		end
		return false
	end

	local function visivel(x)
		local o = x
		while o and o ~= playerGui do
			if o:IsA("GuiObject") and not o.Visible then return false end
			if o:IsA("ScreenGui") and not o.Enabled then return false end
			o = o.Parent
		end
		return true
	end

	local function ehBotao(x) return x:IsA("TextButton") or x:IsA("ImageButton") end
	local function daMinhaGui(d) return d:IsDescendantOf(gui) or d:IsDescendantOf(overlay) end

	-- acha na tela o card/botão do Lixeiro (ou o botão de pegar que está junto dele)
	local function selecionarLixeiro()
		for _, d in ipairs(playerGui:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and not daMinhaGui(d)
				and temPalavra(d.Text, PAL_LIXEIRO) and visivel(d) then
				local alvo = nil
				if d:IsA("TextButton") then
					alvo = d
				else
					local cont = d.Parent
					for _ = 1, 5 do
						if not cont or cont:IsA("ScreenGui") or cont == playerGui then break end
						for _, b in ipairs(cont:GetDescendants()) do
							if ehBotao(b) and visivel(b) then
								if b:IsA("TextButton") and temPalavra(b.Text, PAL_CONFIRMAR) then
									alvo = b
									break
								end
								alvo = alvo or b
							end
						end
						if alvo then break end
						cont = cont.Parent
					end
				end
				if alvo then return alvo end
			end
		end
		return nil
	end

	local function acharConfirmar()
		for _, b in ipairs(playerGui:GetDescendants()) do
			if b:IsA("TextButton") and not daMinhaGui(b) and visivel(b) and temPalavra(b.Text, PAL_CONFIRMAR) then
				return b
			end
		end
		return nil
	end

	-- botão do HUD que abre o painel de empregos (se existir)
	local function acharBotaoPainel()
		for _, b in ipairs(playerGui:GetDescendants()) do
			if b:IsA("TextButton") and not daMinhaGui(b) and visivel(b) and temPalavra(b.Text, PAL_PAINEL) then
				return b
			end
		end
		return nil
	end

	local function esperarPainel(seg)
		local t = os.clock()
		while os.clock() - t < seg do
			if selecionarLixeiro() then return true end
			task.wait(0.4)
		end
		return false
	end

	local function escolherLixeiro()
		local alvo = selecionarLixeiro()
		if not alvo then return false end
		status(4, "Painel aberto: escolhendo Lixeiro...")
		clicarGui(alvo)
		task.wait(1)
		local conf = acharConfirmar()
		if conf then
			clicarGui(conf)
			task.wait(0.5)
		end
		status(4, "Lixeiro: emprego pego! Ligue o Auto Lixeiro em MISSÕES")
		return true
	end

	local function ordenarPorDistancia(lista)
		local r = raiz()
		if r then
			table.sort(lista, function(a, b)
				local pa, pb = posicaoDe(a), posicaoDe(b)
				if not pa then return false end
				if not pb then return true end
				return (pa - r.Position).Magnitude < (pb - r.Position).Magnitude
			end)
		end
		return lista
	end

	local ocupado = false
	local function pegarLixeiro()
		if ocupado then return end
		ocupado = true
		task.spawn(function()
			local ok, err = pcall(function()
				-- 1) painel já aberto
				if escolherLixeiro() then return end

				-- 2) botão de empregos no HUD
				local bp = acharBotaoPainel()
				if bp then
					status(4, "Abrindo o painel de empregos...")
					clicarGui(bp)
					if esperarPainel(4) and escolherLixeiro() then return end
				end

				-- 3) NPC/ponto de emprego no mapa (Lixeiro primeiro, depois qualquer emprego)
				if not fireproximityprompt then
					status(4, "Seu executor não tem fireproximityprompt")
					return
				end
				local cand, vistos = {}, {}
				for _, lista in ipairs({ ordenarPorDistancia(acharPrompts(PAL_LIXEIRO)), ordenarPorDistancia(acharPrompts(PAL_PAINEL)) }) do
					for _, pr in ipairs(lista) do
						if not vistos[pr] then
							vistos[pr] = true
							table.insert(cand, pr)
						end
					end
				end
				if #cand == 0 then
					status(4, "Não achei o NPC/painel. Toque em Escanear e me mande")
					return
				end
				for i = 1, math.min(#cand, 4) do
					status(4, "Indo até o ponto de emprego (" .. i .. ")...")
					if usar(cand[i]) then
						status(4, "Abrindo painel...")
						if esperarPainel(5) and escolherLixeiro() then return end
					end
				end
				status(4, "Não consegui pegar. Toque em Escanear e me mande")
			end)
			if not ok then status(4, "Erro: " .. tostring(err)) end
			ocupado = false
		end)
	end

	criarBotao(listas[4], "Pegar emprego: Lixeiro", 0, "auto", function() pegarLixeiro() end)

	----------------------------------------------------------
	-- TELEPORTE SEGURO (anti-ban): em vez de pular de uma vez pro destino,
	-- desliza em passos pequenos numa velocidade parecida com a de um veículo.
	-- Anti-cheats costumam flagrar "posição mudou 500 studs num frame", não isso.
	-- Toque de novo no botão pra cancelar no meio do caminho.
	----------------------------------------------------------
	local TP_VELOCIDADE = 28 -- studs por segundo (corrida normal ~16; abaixo de ~35 passa batido)
	local tpId = 0
	local tpAndando = false

	local function tpSeguro(destino, rotulo)
		if tpAndando then
			tpId += 1 -- cancela o teleporte atual
			tpAndando = false
			status(4, "Teleporte cancelado")
			return
		end
		local c = meuJogador.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not (hum and raiz()) then
			status(4, "Sem personagem pra teleportar")
			return
		end
		tpId += 1
		local meu = tpId
		tpAndando = true
		task.spawn(function()
			local alvo = destino + Vector3.new(0, 3, 0)
			while meu == tpId do
				local r = raiz()
				if not r or hum.Health <= 0 then break end
				local falta = alvo - r.Position
				local dist = falta.Magnitude
				if dist <= 3 then
					status(4, rotulo .. ": cheguei!")
					break
				end
				local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
				local passo = math.min(TP_VELOCIDADE * dt, dist)
				r.CFrame = CFrame.new(r.Position + falta.Unit * passo) * r.CFrame.Rotation
				r.AssemblyLinearVelocity = Vector3.zero -- sem gravidade/queda durante o trajeto
				status(4, rotulo .. ": " .. math.floor(dist) .. " studs...")
			end
			if meu == tpId then tpAndando = false end
		end)
	end

	local function tpPara(palavras, rotulo)
		local lista = ordenarPorDistancia(acharPrompts(palavras))
		for _, pr in ipairs(lista) do
			local pos = posicaoDe(pr)
			if pos then
				tpSeguro(pos, rotulo)
				return
			end
		end
		status(4, rotulo .. ": não achei. Use Escanear e me mande")
	end

	criarBotao(listas[4], "TP seguro: NPC do Lixeiro", 72, "sem ban", function()
		tpPara({ "lixeiro", "garbage", "sanit", "coletor" }, "TP NPC Lixeiro")
	end)
	criarBotao(listas[4], "TP seguro: lixeira mais perto", 108, "sem ban", function()
		tpPara({ "lixo", "lixeira", "trash" }, "TP lixeira")
	end)

	criarBotao(listas[4], "Escanear telas (copiar)", 36, "copiar", function()
		local linhas, n = {}, 0
		for _, d in ipairs(playerGui:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and #d.Text < 60
				and not daMinhaGui(d) and visivel(d) then
				n += 1
				if n <= 150 then
					table.insert(linhas, d.ClassName .. " | " .. d.Text .. " | " .. d:GetFullName())
				end
			end
		end
		table.insert(linhas, "PROMPTS DE EMPREGO:")
		local todos = acharPrompts({ "emprego", "job", "trabalh", "contrat", "lixeiro", "lixo", "garbage" })
		for _, pr in ipairs(todos) do
			table.insert(linhas, nomeDe(pr) .. " | " .. pr:GetFullName())
		end
		local txt = table.concat(linhas, "\n")
		if copiar then
			pcall(copiar, txt)
			status(4, n .. " textos e " .. #todos .. " pontos copiados (cole no chat)")
		else
			print(txt)
			status(4, n .. " textos no console (F9)")
		end
	end)
end

-- 5) CRÉDITOS
criarBotao(listas[6], "Criado por", 0, "kikobots")
criarBotao(listas[6], "Discord", 36, "copiar link", function()
	if copiar then
		pcall(copiar, DISCORD)
		status(6, "Link do Discord copiado!")
	else
		status(6, "discord.gg/hC9sUpvfB")
	end
end)

------------------------------------------------------------
-- BOTÃO ABRIR/FECHAR (arrasta sozinho)
------------------------------------------------------------
local botao = Instance.new("Frame")
botao.Size = UDim2.new(0, 40, 0, 40)
botao.Position = UDim2.new(0, 60, 0.5, -20)
botao.BackgroundColor3 = FUNDO
botao.BackgroundTransparency = 0.1
botao.BorderSizePixel = 0
botao.Parent = gui
arredondar(botao, 12)

local gradBotao = Instance.new("UIGradient")
gradBotao.Rotation = 90
gradBotao.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 30, 33)),
	ColorSequenceKeypoint.new(1, ROXO_ESCURO),
})
gradBotao.Parent = botao

local bordaBotao = Instance.new("UIStroke")
bordaBotao.Color = ROXO
bordaBotao.Thickness = 2
bordaBotao.Transparency = 0.2
bordaBotao.Parent = botao

texto(botao, "C", 16, Color3.new(1, 1, 1), true, true)

arrastar(botao, botao, function()
	painel.Visible = not painel.Visible
end)


------------------------------------------------------------
-- ABA PERSONALIZAÇÃO: miras e céu
------------------------------------------------------------
local Lighting = game:GetService("Lighting")

local MIRAS = {
	{ "Cruz", "+" }, { "Ponto", "●" }, { "Círculo", "○" }, { "Coração", "♥" },
	{ "X", "✕" }, { "Estrela", "★" }, { "Diamante", "◆" }, { "Alvo", "⊕" },
}
local CORES_MIRA = {
	{ "Vermelho", Color3.fromRGB(220, 38, 38) }, { "Branco", Color3.fromRGB(255, 255, 255) },
	{ "Verde", Color3.fromRGB(60, 220, 90) }, { "Azul", Color3.fromRGB(60, 140, 255) },
	{ "Rosa", Color3.fromRGB(255, 110, 190) }, { "Amarelo", Color3.fromRGB(255, 220, 60) },
	{ "Ciano", Color3.fromRGB(60, 230, 230) },
}
local miraAtiva, miraIdx, corIdx, miraTam = false, 1, 1, 28

local miraLabel = Instance.new("TextLabel")
miraLabel.AnchorPoint = Vector2.new(0.5, 0.5)
miraLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
miraLabel.Size = UDim2.fromOffset(120, 120)
miraLabel.BackgroundTransparency = 1
miraLabel.Font = Enum.Font.Arial
miraLabel.TextStrokeTransparency = 0.4
miraLabel.Visible = false
miraLabel.Parent = overlay

local function aplicarMira()
	miraLabel.Text = MIRAS[miraIdx][2]
	miraLabel.TextSize = miraTam
	miraLabel.TextColor3 = CORES_MIRA[corIdx][2]
	miraLabel.Visible = miraAtiva
end
aplicarMira()

criarToggle(listas[5], "Mira personalizada", 0, function(v)
	miraAtiva = v
	aplicarMira()
end)
criarBotao(listas[5], "Estilo da mira", 36, MIRAS[1][1], function(d)
	miraIdx = miraIdx % #MIRAS + 1
	d.Text = MIRAS[miraIdx][1]
	aplicarMira()
end)
criarBotao(listas[5], "Cor da mira", 72, CORES_MIRA[1][1], function(d)
	corIdx = corIdx % #CORES_MIRA + 1
	d.Text = CORES_MIRA[corIdx][1]
	aplicarMira()
end)
criarSlider(listas[5], "Tamanho", 108, 10, 100, miraTam, "", function(v)
	miraTam = v
	aplicarMira()
end)

-- Céu
local CEUS = {
	{ "Dia", Color3.fromRGB(140, 140, 150), Color3.fromRGB(150, 150, 160), Color3.fromRGB(190, 210, 255), 100000 },
	{ "Noite", Color3.fromRGB(25, 25, 55), Color3.fromRGB(30, 30, 70), Color3.fromRGB(15, 15, 40), 100000 },
	{ "Pôr do sol", Color3.fromRGB(200, 110, 60), Color3.fromRGB(230, 130, 70), Color3.fromRGB(255, 150, 90), 100000 },
	{ "Vermelho", Color3.fromRGB(150, 30, 30), Color3.fromRGB(190, 40, 40), Color3.fromRGB(120, 10, 10), 100000 },
	{ "Roxo", Color3.fromRGB(90, 40, 140), Color3.fromRGB(120, 60, 180), Color3.fromRGB(80, 30, 120), 100000 },
	{ "Neblina", Color3.fromRGB(170, 170, 175), Color3.fromRGB(190, 190, 195), Color3.fromRGB(190, 190, 195), 300 },
}
local ceuAtivo, ceuIdx, horaCeu = false, 1, 14
local ceuOriginal = nil

local function guardarCeu()
	local at = Lighting:FindFirstChildOfClass("Atmosphere")
	ceuOriginal = {
		ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient, FogColor = Lighting.FogColor,
		FogEnd = Lighting.FogEnd, atmCor = at and at.Color,
	}
end

local function restaurarCeu()
	if not ceuOriginal then return end
	for k, v in pairs(ceuOriginal) do
		if k ~= "atmCor" then pcall(function() Lighting[k] = v end) end
	end
	local at = Lighting:FindFirstChildOfClass("Atmosphere")
	if at and ceuOriginal.atmCor then at.Color = ceuOriginal.atmCor end
end

RunService.RenderStepped:Connect(function()
	if ceuAtivo then
		local t = CEUS[ceuIdx]
		Lighting.ClockTime = horaCeu
		Lighting.Ambient = t[2]
		Lighting.OutdoorAmbient = t[3]
		Lighting.FogColor = t[4]
		Lighting.FogEnd = t[5]
		local at = Lighting:FindFirstChildOfClass("Atmosphere")
		if at then at.Color = t[4] end
	end
end)

criarToggle(listas[5], "Céu personalizado", 144, function(v)
	if v then guardarCeu() else restaurarCeu() end
	ceuAtivo = v
end)
criarBotao(listas[5], "Tema do céu", 180, CEUS[1][1], function(d)
	ceuIdx = ceuIdx % #CEUS + 1
	d.Text = CEUS[ceuIdx][1]
end)
criarSlider(listas[5], "Hora do dia", 216, 0, 24, horaCeu, "h", function(v) horaCeu = v end)
