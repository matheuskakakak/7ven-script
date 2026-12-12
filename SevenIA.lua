-- SEVEN IA | Assistente dentro do jogo (Gemini) que analisa o jogo, escreve scripts e testa na hora
-- A chave pode vir de: getgenv().SEVEN_AI_KEY (colocada no loader) ou do arquivo salvo no executor.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local meuJogador = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G

-- se já estiver aberto, fecha o anterior
if genv.SEVEN_IA_FECHAR then pcall(genv.SEVEN_IA_FECHAR) end

------------------------------------------------------------
-- CONFIG
------------------------------------------------------------
local MODELOS = { "gemini-3.8-flash", "gemini-3.5-flash" }
local URL_BASE = "https://generativelanguage.googleapis.com/v1beta/models/"
local ARQUIVO_CHAVE = "seven_ia_chave.txt"

local function lerChaveSalva()
	if isfile and readfile then
		local ok, t = pcall(function()
			if isfile(ARQUIVO_CHAVE) then return readfile(ARQUIVO_CHAVE) end
			return ""
		end)
		if ok and t then return (tostring(t):gsub("%s+", "")) end
	end
	return ""
end

local chave = tostring(genv.SEVEN_AI_KEY or "")
if chave == "" then chave = lerChaveSalva() end

local SISTEMA = [==[
Voce e a SEVEN IA, um assistente que roda dentro do jogo Roblox do usuario, via executor (Delta, celular).
Voce escreve scripts Luau que rodam no CLIENTE e sao executados na hora, automaticamente, com loadstring.

REGRAS:
1. Responda sempre em portugues do Brasil, curto e direto, sem emojis.
2. Ao receber um pedido, explique em ate 2 frases e entregue UM bloco de codigo completo dentro de ```lua ... ```.
3. Funcoes de ajuda que ja existem no script (use sempre):
   SEVEN.conectar(sinal, funcao)  conecta um evento e permite parar depois
   SEVEN.criar(instancia)         registra a instancia para ser destruida ao parar
   SEVEN.loop(intervalo, funcao)  repete a funcao ate o usuario parar
   SEVEN.ativo()                  true enquanto o script nao foi parado
   SEVEN.log(texto)               mostra texto no chat
   Nunca faca while true sem task.wait e sem checar SEVEN.ativo().
4. Use so funcoes que existem no executor. Confira antes, por exemplo: if fireproximityprompt then ... end. A lista do que existe esta nos dados do jogo.
5. Use nomes reais de objetos dos dados do jogo. Se nao souber o nome exato, procure por nome parcial dentro do codigo.
6. Se o codigo der erro, voce recebera a mensagem de erro. Corrija e envie o codigo completo de novo.
7. Se algo depende do servidor e nao da para fazer no cliente, diga isso claramente em vez de inventar.
8. Quando o pedido for automacao ou vantagem (farm, mira, teleporte), avise em uma frase que o jogo pode detectar e punir.
9. GUI, ESP e efeitos visuais devem ser criados com SEVEN.criar para poder remover depois.
]==]

local PEDIDO_ANALISE = "Analise o jogo com base nos dados do sistema. Diga em 4 a 6 linhas curtas qual e o jogo, o que da para fazer nele com scripts de cliente e de 3 sugestoes de pedidos que eu posso fazer. Nao gere codigo agora."

------------------------------------------------------------
-- UTILIDADES
------------------------------------------------------------
-- remove emojis e simbolos de figura de textos vindos da IA
local function limpar(s)
	s = s:gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", "")
	s = s:gsub("\226[\152-\158][\128-\191]", "")
	s = s:gsub("\239\184\143", "")
	return s
end

local function tem(nome)
	local ok, v = pcall(function() return genv[nome] end)
	return ok and v ~= nil
end

local req = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)

------------------------------------------------------------
-- ANÁLISE DO JOGO
------------------------------------------------------------
local function coletarInfoJogo()
	local linhas = {}
	local function add(t) table.insert(linhas, t) end

	local nome = "desconhecido"
	pcall(function() nome = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
	add("Jogo: " .. nome .. " (PlaceId " .. tostring(game.PlaceId) .. ")")
	add("Jogadores: " .. #Players:GetPlayers() .. "/" .. tostring(Players.MaxPlayers))
	add("Meu jogador: " .. meuJogador.Name)

	local char = meuJogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		add("Humanoid: vida " .. tostring(math.floor(hum.Health)) .. "/" .. tostring(math.floor(hum.MaxHealth))
			.. ", velocidade " .. tostring(hum.WalkSpeed) .. ", rig " .. tostring(hum.RigType.Name))
	end

	local tools = {}
	local mochila = meuJogador:FindFirstChildOfClass("Backpack")
	for _, pai in ipairs({ mochila, char }) do
		if pai then
			for _, x in ipairs(pai:GetChildren()) do
				if x:IsA("Tool") then table.insert(tools, x.Name) end
			end
		end
	end
	add("Ferramentas comigo: " .. (#tools > 0 and table.concat(tools, ", ") or "nenhuma"))

	local ls = meuJogador:FindFirstChild("leaderstats")
	if ls then
		local v = {}
		for _, x in ipairs(ls:GetChildren()) do
			pcall(function() table.insert(v, x.Name .. "=" .. tostring(x.Value)) end)
		end
		add("Leaderstats: " .. table.concat(v, ", "))
	end

	pcall(function()
		local times = {}
		for _, t in ipairs(game:GetService("Teams"):GetTeams()) do table.insert(times, t.Name) end
		if #times > 0 then add("Times: " .. table.concat(times, ", ")) end
		if meuJogador.Team then add("Meu time: " .. meuJogador.Team.Name) end
	end)

	local exec = "desconhecido"
	if identifyexecutor then pcall(function() exec = tostring(identifyexecutor()) end) end
	local fns = {}
	for _, f in ipairs({ "fireproximityprompt", "firetouchinterest", "fireclickdetector", "firesignal", "hookmetamethod",
		"getrawmetatable", "getconnections", "Drawing", "writefile", "readfile", "request", "mouse1click",
		"mousemoverel", "setclipboard", "gethui", "getcustomasset", "getnilinstances", "getgc", "setfpscap" }) do
		if tem(f) then table.insert(fns, f) end
	end
	add("Executor: " .. exec .. ". Funcoes disponiveis: " .. table.concat(fns, ", "))

	local filhos = {}
	for _, x in ipairs(workspace:GetChildren()) do
		if #filhos < 40 and x.ClassName ~= "Terrain" and x.ClassName ~= "Camera" and not Players:GetPlayerFromCharacter(x) then
			table.insert(filhos, x.Name .. " (" .. x.ClassName .. ")")
		end
	end
	add("Workspace: " .. table.concat(filhos, "; "))

	local remotos, i = {}, 0
	for _, x in ipairs(ReplicatedStorage:GetDescendants()) do
		i += 1
		if i % 1500 == 0 then task.wait() end
		if x:IsA("RemoteEvent") or x:IsA("RemoteFunction") or x:IsA("UnreliableRemoteEvent") then
			if #remotos < 80 then table.insert(remotos, x.ClassName .. ":" .. x:GetFullName()) end
		end
	end
	add("Remotes em ReplicatedStorage (" .. #remotos .. " mostrados): " .. table.concat(remotos, "; "))

	local guis = {}
	local pg = meuJogador:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, x in ipairs(pg:GetChildren()) do
			if #guis < 30 then table.insert(guis, x.Name) end
		end
	end
	add("ScreenGuis: " .. table.concat(guis, ", "))

	local prompts, nPrompts, nClick, nSeat, j = {}, 0, 0, 0, 0
	for _, x in ipairs(workspace:GetDescendants()) do
		j += 1
		if j % 1500 == 0 then task.wait() end
		if j > 80000 then break end
		if x:IsA("ProximityPrompt") then
			nPrompts += 1
			if #prompts < 25 then
				local dono = x.Parent and x.Parent.Name or "?"
				table.insert(prompts, x.ActionText .. " | " .. x.ObjectText .. " | em " .. dono)
			end
		elseif x:IsA("ClickDetector") then
			nClick += 1
		elseif x:IsA("Seat") or x:IsA("VehicleSeat") then
			nSeat += 1
		end
	end
	add("ProximityPrompts: " .. nPrompts .. " (exemplos: " .. table.concat(prompts, "; ") .. ")")
	add("ClickDetectors: " .. nClick .. ". Assentos: " .. nSeat)

	local txt = table.concat(linhas, "\n")
	if #txt > 7000 then txt = txt:sub(1, 7000) end
	return txt
end

------------------------------------------------------------
-- CHAMADA DA IA (Gemini)
------------------------------------------------------------
local historico = {}
local sistemaAtual = SISTEMA

local function adicionarHist(papel, texto)
	table.insert(historico, { role = papel, parts = { { text = texto } } })
	while #historico > 14 do table.remove(historico, 1) end
	while historico[1] and historico[1].role ~= "user" do table.remove(historico, 1) end
end

local function chamarGemini()
	if not req then return nil, "Seu executor nao tem request/http_request", false end
	if chave == "" then return nil, "Chave vazia", true end
	local corpo = HttpService:JSONEncode({
		systemInstruction = { parts = { { text = sistemaAtual } } },
		contents = historico,
	})
	local ultimoErro = "Falha desconhecida"
	for _, modelo in ipairs(MODELOS) do
		local okReq, res = pcall(req, {
			Url = URL_BASE .. modelo .. ":generateContent",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["x-goog-api-key"] = chave },
			Body = corpo,
		})
		if not okReq or not res then
			ultimoErro = "Sem resposta da internet"
		else
			local dados = nil
			pcall(function() dados = HttpService:JSONDecode(res.Body) end)
			if res.StatusCode == 200 and dados then
				local cand = dados.candidates and dados.candidates[1]
				local partes = cand and cand.content and cand.content.parts
				if partes then
					local texto = {}
					for _, p in ipairs(partes) do
						if p.text and not p.thought then table.insert(texto, p.text) end
					end
					if #texto > 0 then return table.concat(texto, ""), nil, false end
				end
				local motivo = (cand and cand.finishReason) or (dados.promptFeedback and dados.promptFeedback.blockReason) or "vazia"
				return nil, "Resposta bloqueada ou vazia (" .. tostring(motivo) .. ")", false
			end
			local msg = (dados and dados.error and dados.error.message) or ("HTTP " .. tostring(res.StatusCode))
			ultimoErro = "HTTP " .. tostring(res.StatusCode) .. ": " .. tostring(msg)
			if res.StatusCode == 401 or res.StatusCode == 403 or res.StatusCode == 400 then
				return nil, ultimoErro, true
			end
			if res.StatusCode == 429 then
				return nil, "Limite de uso da chave atingido. Espere um pouco e tente de novo.", false
			end
		end
	end
	return nil, ultimoErro, false
end

local function enviarParaIA(texto)
	adicionarHist("user", texto)
	local resp, err, fatal = chamarGemini()
	if not resp then
		table.remove(historico)
		return nil, err, fatal
	end
	adicionarHist("model", resp)
	return resp, nil, false
end

------------------------------------------------------------
-- EXECUÇÃO DOS SCRIPTS DA IA
------------------------------------------------------------
local geracao = 0
local registro = { conexoes = {}, objetos = {} }

local function pararTudo()
	geracao += 1
	for _, c in ipairs(registro.conexoes) do pcall(function() c:Disconnect() end) end
	for _, o in ipairs(registro.objetos) do pcall(function() o:Destroy() end) end
	registro = { conexoes = {}, objetos = {} }
end

local function criarSEVEN(logar)
	local minha = geracao
	local s = { _erro = nil }
	function s.ativo() return geracao == minha end
	function s.log(...) logar(...) end
	function s.conectar(sinal, fn)
		local c = sinal:Connect(function(...)
			if geracao ~= minha then return end
			local ok, e = pcall(fn, ...)
			if not ok then
				if not s._erro then s._erro = tostring(e) end
				logar("Erro: " .. tostring(e))
			end
		end)
		table.insert(registro.conexoes, c)
		return c
	end
	function s.criar(obj)
		table.insert(registro.objetos, obj)
		return obj
	end
	function s.loop(intervalo, fn)
		task.spawn(function()
			while geracao == minha do
				local ok, e = pcall(fn)
				if not ok then
					if not s._erro then s._erro = tostring(e) end
					logar("Erro no loop: " .. tostring(e))
					return
				end
				task.wait(intervalo or 0.1)
			end
		end)
	end
	return s
end

local baseEnv = nil
pcall(function() baseEnv = getfenv(1) end)

local function executar(code)
	local fn, e = loadstring(code, "SevenIA")
	if not fn then return false, "Sintaxe: " .. tostring(e) end

	local logs = {}
	local function logar(...)
		local partes = {}
		for _, v in ipairs({ ... }) do table.insert(partes, tostring(v)) end
		table.insert(logs, table.concat(partes, " "))
	end
	local s = criarSEVEN(logar)
	local env = setmetatable({ SEVEN = s, print = logar, warn = logar }, {
		__index = function(_, k)
			local v = nil
			if baseEnv then v = baseEnv[k] end
			if v == nil then v = genv[k] end
			return v
		end,
	})
	if setfenv then pcall(setfenv, fn, env) end
	if getgenv then pcall(function() getgenv().SEVEN = s end) end

	local terminou, ok, err = false, nil, nil
	task.spawn(function()
		ok, err = pcall(fn)
		terminou = true
	end)
	local t = os.clock()
	while not terminou and os.clock() - t < 4 do task.wait(0.1) end
	task.wait(0.3) -- deixa erros de eventos e loops aparecerem

	if terminou and not ok then return false, tostring(err) end
	if s._erro then return false, s._erro end
	local saida = table.concat(logs, "\n")
	if #saida > 600 then saida = saida:sub(1, 600) .. "..." end
	if not terminou then saida = saida .. "\n(continua rodando em segundo plano)" end
	return true, saida
end

------------------------------------------------------------
-- INTERFACE
------------------------------------------------------------
local ROXO = Color3.fromRGB(168, 85, 247)
local ROXO_ESC = Color3.fromRGB(76, 29, 149)
local FUNDO = Color3.fromRGB(10, 6, 18)
local PAINEL = Color3.fromRGB(24, 16, 40)
local TEXTO = Color3.fromRGB(240, 236, 250)
local MUTE = Color3.fromRGB(160, 150, 185)
local COR_ERRO = Color3.fromRGB(248, 113, 113)
local COR_OK = Color3.fromRGB(74, 222, 128)

local function criar(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = pai
	return o
end

local function arredondar(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
	return c
end

local function borda(o, cor, espessura)
	local s = Instance.new("UIStroke")
	s.Color = cor
	s.Thickness = espessura or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function acolchoar(o, px)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = o
	return p
end

local gui = Instance.new("ScreenGui")
gui.Name = "SEVEN_IA"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okG = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not okG or not gui.Parent then gui.Parent = meuJogador:WaitForChild("PlayerGui") end

local conexoesUI = {}

-- arrastar (mouse e toque). Se soltar sem mover, conta como clique.
local function arrastavel(handle, alvo, aoClicar)
	local arrastando, inicio, posIni, moveu = false, nil, nil, false
	table.insert(conexoesUI, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			arrastando = true
			moveu = false
			inicio = input.Position
			posIni = alvo.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					arrastando = false
					if not moveu and aoClicar then aoClicar() end
				end
			end)
		end
	end))
	table.insert(conexoesUI, UserInputService.InputChanged:Connect(function(input)
		if arrastando and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - inicio
			if d.Magnitude > 6 then moveu = true end
			alvo.Position = UDim2.new(posIni.X.Scale, posIni.X.Offset + d.X, posIni.Y.Scale, posIni.Y.Offset + d.Y)
		end
	end))
end

local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 400)
local W = math.min(400, vp.X - 24)
local H = math.min(330, vp.Y - 24)

local janela = criar("Frame", {
	Size = UDim2.fromOffset(W, H),
	Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
	BackgroundColor3 = FUNDO,
	BorderSizePixel = 0,
	Active = true,
}, gui)
arredondar(janela, 12)
borda(janela, ROXO, 1.5)

local cabeca = criar("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = ROXO_ESC,
	BorderSizePixel = 0,
}, janela)
arredondar(cabeca, 12)

criar("TextLabel", {
	Size = UDim2.new(0, 160, 1, 0),
	Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1,
	Text = "SEVEN IA",
	TextColor3 = TEXTO,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
}, cabeca)

local function botao(texto, props, pai, fn)
	props.Text = texto
	props.BackgroundColor3 = props.BackgroundColor3 or PAINEL
	props.TextColor3 = TEXTO
	props.Font = Enum.Font.GothamBold
	props.TextSize = props.TextSize or 12
	props.BorderSizePixel = 0
	props.AutoButtonColor = true
	local b = criar("TextButton", props, pai)
	arredondar(b, 8)
	b.MouseButton1Click:Connect(fn)
	return b
end

arrastavel(cabeca, janela)

-- bolinha para minimizar (também arrastável)
local bolinha = criar("TextButton", {
	Size = UDim2.fromOffset(46, 46),
	Position = UDim2.new(0, 16, 0.4, 0),
	BackgroundColor3 = ROXO_ESC,
	Text = "IA",
	TextColor3 = TEXTO,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	AutoButtonColor = false,
	Visible = false,
	BorderSizePixel = 0,
}, gui)
arredondar(bolinha, 23)
borda(bolinha, ROXO, 2)
arrastavel(bolinha, bolinha, function()
	bolinha.Visible = false
	janela.Visible = true
end)

local corpo = criar("Frame", {
	Size = UDim2.new(1, 0, 1, -34),
	Position = UDim2.fromOffset(0, 34),
	BackgroundTransparency = 1,
}, janela)

------------------------------------------------------------
-- tela da chave
------------------------------------------------------------
local telaChave = criar("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, corpo)

criar("TextLabel", {
	Size = UDim2.new(1, -24, 0, 22),
	Position = UDim2.fromOffset(12, 14),
	BackgroundTransparency = 1,
	Text = "Chave da API do Gemini",
	TextColor3 = TEXTO,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
}, telaChave)

criar("TextLabel", {
	Size = UDim2.new(1, -24, 0, 48),
	Position = UDim2.fromOffset(12, 40),
	BackgroundTransparency = 1,
	Text = "Cole sua chave abaixo. Ela fica salva so no seu executor. Depois a IA analisa o jogo e voce pede o que quiser.",
	TextColor3 = MUTE,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, telaChave)

local caixaChave = criar("TextBox", {
	Size = UDim2.new(1, -24, 0, 38),
	Position = UDim2.fromOffset(12, 96),
	BackgroundColor3 = PAINEL,
	Text = chave,
	PlaceholderText = "Cole a chave aqui",
	PlaceholderColor3 = MUTE,
	TextColor3 = TEXTO,
	Font = Enum.Font.Code,
	TextSize = 12,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	BorderSizePixel = 0,
}, telaChave)
arredondar(caixaChave, 8)
borda(caixaChave, ROXO_ESC, 1)
acolchoar(caixaChave, 6)

local erroChave = criar("TextLabel", {
	Size = UDim2.new(1, -24, 0, 40),
	Position = UDim2.fromOffset(12, 142),
	BackgroundTransparency = 1,
	Text = "",
	TextColor3 = COR_ERRO,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, telaChave)

------------------------------------------------------------
-- tela do chat
------------------------------------------------------------
local telaChat = criar("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false }, corpo)

local rolagem = criar("ScrollingFrame", {
	Size = UDim2.new(1, -12, 1, -82),
	Position = UDim2.fromOffset(6, 4),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = ROXO,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, telaChat)
local lista = Instance.new("UIListLayout")
lista.SortOrder = Enum.SortOrder.LayoutOrder
lista.Padding = UDim.new(0, 6)
lista.Parent = rolagem

local ordem = 0
local function rolarFim()
	task.defer(function()
		task.wait()
		pcall(function() rolagem.CanvasPosition = Vector2.new(0, 1e6) end)
	end)
end

local function addMsg(texto, tipo)
	local corFundo, corTexto = PAINEL, TEXTO
	if tipo == "user" then corFundo = ROXO_ESC end
	if tipo == "sys" then corFundo, corTexto = FUNDO, MUTE end
	if tipo == "err" then corFundo, corTexto = Color3.fromRGB(58, 20, 28), COR_ERRO end
	if tipo == "ok" then corFundo, corTexto = PAINEL, COR_OK end
	ordem += 1
	local f = criar("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = corFundo,
		BorderSizePixel = 0,
		LayoutOrder = ordem,
	}, rolagem)
	arredondar(f, 8)
	acolchoar(f, 7)
	local l = criar("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = texto,
		TextColor3 = corTexto,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, f)
	rolarFim()
	return f, l
end

-- executar automaticamente (liga/desliga na barra)
local autoExecutar = true
local processarResposta -- definida abaixo

local function tentarExecutar(code, tentativa)
	local ok, saida = executar(code)
	if ok then
		addMsg("Executado com sucesso." .. ((saida ~= "" and ("\nSaida:\n" .. saida)) or ""), "ok")
		return
	end
	addMsg("Erro ao executar:\n" .. tostring(saida), "err")
	if tentativa < 2 then
		addMsg("Pedindo correcao para a IA...", "sys")
		local resp, err = enviarParaIA("O codigo deu este erro ao executar no jogo:\n" .. tostring(saida)
			.. "\n\nCorrija e envie o codigo completo de novo.")
		if resp then
			processarResposta(resp, tentativa + 1)
		else
			addMsg("Erro: " .. tostring(err), "err")
		end
	end
end

local function addCodigo(code, tentativa)
	ordem += 1
	local f = criar("Frame", {
		Size = UDim2.new(1, -4, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(14, 10, 24),
		BorderSizePixel = 0,
		LayoutOrder = ordem,
	}, rolagem)
	arredondar(f, 8)
	borda(f, ROXO_ESC, 1)
	acolchoar(f, 7)
	local ordemInterna = Instance.new("UIListLayout")
	ordemInterna.SortOrder = Enum.SortOrder.LayoutOrder
	ordemInterna.Padding = UDim.new(0, 5)
	ordemInterna.Parent = f

	local previa, n = {}, 0
	for linha in (code .. "\n"):gmatch("(.-)\n") do
		n += 1
		if n <= 14 then table.insert(previa, linha) end
	end
	local textoPrevia = table.concat(previa, "\n")
	if n > 14 then textoPrevia = textoPrevia .. "\n... (mais " .. (n - 14) .. " linhas)" end

	criar("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = textoPrevia,
		TextColor3 = Color3.fromRGB(200, 190, 230),
		Font = Enum.Font.Code,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = 1,
	}, f)

	local linhaBt = criar("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = 2 }, f)
	botao("Executar de novo", { Size = UDim2.new(0.5, -3, 1, 0), BackgroundColor3 = ROXO_ESC }, linhaBt, function()
		if ocupadoGlobal then return end
		task.spawn(function() tentarExecutar(code, 2) end)
	end)
	local bCopiar = botao("Copiar codigo", { Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0) }, linhaBt, function()
		if setclipboard then pcall(setclipboard, code) end
	end)
	rolarFim()
	return f
end

-- separa explicação e blocos de código da resposta
processarResposta = function(texto, tentativa)
	local codigos = {}
	for bloco in texto:gmatch("```[%w]*\n?(.-)```") do
		if #bloco > 0 then table.insert(codigos, bloco) end
	end
	local explicacao = texto:gsub("```[%w]*\n?.-```", "")
	explicacao = limpar(explicacao):gsub("^%s+", ""):gsub("%s+$", "")
	if explicacao ~= "" then addMsg(explicacao, "ia") end
	for _, code in ipairs(codigos) do
		addCodigo(code, tentativa)
		if autoExecutar then
			tentarExecutar(code, tentativa)
		end
	end
end

------------------------------------------------------------
-- fluxo de envio
------------------------------------------------------------
ocupadoGlobal = false

local function enviarMensagem(texto)
	if ocupadoGlobal then return end
	texto = texto:gsub("^%s+", ""):gsub("%s+$", "")
	if texto == "" then return end
	ocupadoGlobal = true
	addMsg(texto, "user")
	task.spawn(function()
		local ok, e = pcall(function()
			local pens = addMsg("Pensando...", "sys")
			local resp, err = enviarParaIA(texto)
			pens:Destroy()
			if not resp then
				addMsg("Erro: " .. tostring(err), "err")
				return
			end
			processarResposta(resp, 0)
		end)
		if not ok then addMsg("Erro interno: " .. tostring(e), "err") end
		ocupadoGlobal = false
	end)
end

local function mostrarChave(msg)
	telaChat.Visible = false
	telaChave.Visible = true
	erroChave.Text = msg or ""
end

local function iniciarAnalise()
	ocupadoGlobal = true
	task.spawn(function()
		local ok, e = pcall(function()
			local pens = addMsg("Analisando o jogo...", "sys")
			local info = coletarInfoJogo()
			sistemaAtual = SISTEMA .. "\n\nDADOS DO JOGO ATUAL:\n" .. info
			historico = {}
			local resp, err, fatal = enviarParaIA(PEDIDO_ANALISE)
			pens:Destroy()
			if not resp then
				if fatal then
					mostrarChave("Chave recusada: " .. tostring(err))
				else
					addMsg("Erro: " .. tostring(err), "err")
				end
				return
			end
			processarResposta(resp, 0)
		end)
		if not ok then addMsg("Erro interno: " .. tostring(e), "err") end
		ocupadoGlobal = false
	end)
end

local function entrarNoChat()
	telaChave.Visible = false
	telaChat.Visible = true
	iniciarAnalise()
end

botao("Continuar", {
	Size = UDim2.new(1, -24, 0, 38),
	Position = UDim2.new(0, 12, 1, -52),
	BackgroundColor3 = ROXO_ESC,
	TextSize = 14,
}, telaChave, function()
	local nova = (caixaChave.Text:gsub("%s+", ""))
	if nova == "" then
		erroChave.Text = "Cole a chave primeiro."
		return
	end
	chave = nova
	erroChave.Text = ""
	if writefile then pcall(writefile, ARQUIVO_CHAVE, chave) end
	entrarNoChat()
end)

-- barra de ferramentas e entrada
local barra = criar("Frame", {
	Size = UDim2.new(1, -12, 0, 26),
	Position = UDim2.new(0, 6, 1, -70),
	BackgroundTransparency = 1,
}, telaChat)

botao("Parar", { Size = UDim2.new(0.25, -4, 1, 0) }, barra, function()
	pararTudo()
	addMsg("Todos os scripts da IA foram parados e removidos.", "sys")
end)
botao("Novo", { Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new(0.25, 0, 0, 0) }, barra, function()
	if ocupadoGlobal then return end
	historico = {}
	for _, x in ipairs(rolagem:GetChildren()) do
		if x:IsA("Frame") then x:Destroy() end
	end
	addMsg("Conversa limpa. Peca algo para a IA.", "sys")
end)
local bAuto = botao("Auto: sim", { Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new(0.5, 0, 0, 0) }, barra, function() end)
bAuto.MouseButton1Click:Connect(function()
	autoExecutar = not autoExecutar
	bAuto.Text = autoExecutar and "Auto: sim" or "Auto: nao"
end)
botao("Chave", { Size = UDim2.new(0.25, -4, 1, 0), Position = UDim2.new(0.75, 0, 0, 0) }, barra, function()
	mostrarChave("")
end)

local caixa = criar("TextBox", {
	Size = UDim2.new(1, -84, 0, 34),
	Position = UDim2.new(0, 6, 1, -40),
	BackgroundColor3 = PAINEL,
	Text = "",
	PlaceholderText = "Peca algo para a IA...",
	PlaceholderColor3 = MUTE,
	TextColor3 = TEXTO,
	Font = Enum.Font.Gotham,
	TextSize = 13,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	BorderSizePixel = 0,
}, telaChat)
arredondar(caixa, 8)
borda(caixa, ROXO_ESC, 1)
acolchoar(caixa, 6)

local function enviarDaCaixa()
	local t = caixa.Text
	caixa.Text = ""
	enviarMensagem(t)
end
botao("Enviar", {
	Size = UDim2.new(0, 66, 0, 34),
	Position = UDim2.new(1, -72, 1, -40),
	BackgroundColor3 = ROXO_ESC,
}, telaChat, enviarDaCaixa)
caixa.FocusLost:Connect(function(enter)
	if enter then enviarDaCaixa() end
end)

------------------------------------------------------------
-- botões da cabeça: minimizar e fechar
------------------------------------------------------------
local function fechar()
	pararTudo()
	for _, c in ipairs(conexoesUI) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
	genv.SEVEN_IA_FECHAR = nil
end
genv.SEVEN_IA_FECHAR = fechar

botao("-", { Size = UDim2.fromOffset(28, 24), Position = UDim2.new(1, -66, 0, 5), TextSize = 16 }, cabeca, function()
	janela.Visible = false
	bolinha.Visible = true
end)
botao("X", { Size = UDim2.fromOffset(28, 24), Position = UDim2.new(1, -34, 0, 5), BackgroundColor3 = Color3.fromRGB(150, 40, 60) }, cabeca, fechar)

------------------------------------------------------------
-- início: com chave já salva vai direto, senão pede
------------------------------------------------------------
if chave ~= "" then
	entrarNoChat()
else
	mostrarChave("")
end
