--[[
	CRIA SCRIPT — chat com IA que faz scripts pra qualquer jogo
	• Botão "Cria Script" (arrastável) abre/fecha o chat (também arrastável e com X)
	• Analisa o jogo em que você entrou (mapa, remotes, GUIs, tools) e manda pra IA
	• Você pede um script/menu, ele gera, testa no jogo e corrige sozinho se der erro
	• Cole sua chave da API do Gemini no botão "Sem chave" (fica salva no executor)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local LogService = game:GetService("LogService")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")

local lp = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.CRIA_SCRIPT_UNLOAD then pcall(env.CRIA_SCRIPT_UNLOAD) end

local ARQ_CHAVE = "cria_script_chave.txt"
local MODELOS = {
	{ nome = "Auto",   id = "gemini-3.8-flash" },
	{ nome = "Rápido", id = "gemini-3.5-flash-lite" },
	{ nome = "Forte",  id = "gemini-3.1-pro-preview" },
}

local CHAVE = "AQ.Ab8RN6JFQsvFXyBB_sIUBXdJ5RkkJ0PWVFIPMYlFwnYjtyv6cQ" -- chave padrão (troque no botão da chave)
pcall(function()
	if isfile and isfile(ARQ_CHAVE) then CHAVE = readfile(ARQ_CHAVE):gsub("%s", "") end
end)

local modelo = MODELOS[1]
local autoTestar = true
local historico = {}      -- mensagens da conversa (role/content)
local resumo = ""         -- análise do jogo
local ocupado = false

local requisicao = (syn and syn.request) or request or http_request or (http and http.request)

----------------------------------------------------------------
-- util de UI
----------------------------------------------------------------
local function novo(classe, props, pai)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do o[k] = v end
	if pai then o.Parent = pai end
	return o
end

local function arredonda(o, r)
	novo("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function destinoGui()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	return CoreGui
end

local gui = novo("ScreenGui", {
	Name = "CriaScriptGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
gui.Parent = destinoGui()

local conexoes = {}
local function ligar(sinal, fn)
	local c = sinal:Connect(fn)
	table.insert(conexoes, c)
	return c
end

env.CRIA_SCRIPT_UNLOAD = function()
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end

-- deixa qualquer coisa arrastável (e detecta toque sem arrasto = clique)
local function arrastavel(alca, alvo, aoClicar)
	local arrastando, inicio, pos0, moveu = false, nil, nil, false
	ligar(alca.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			arrastando, inicio, pos0, moveu = true, i.Position, alvo.Position, false
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					arrastando = false
					c:Disconnect()
					if not moveu and aoClicar then aoClicar() end
				end
			end)
		end
	end)
	ligar(UIS.InputChanged, function(i)
		if arrastando and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - inicio
			if d.Magnitude > 6 then moveu = true end
			if moveu then
				alvo.Position = UDim2.new(pos0.X.Scale, pos0.X.Offset + d.X, pos0.Y.Scale, pos0.Y.Offset + d.Y)
			end
		end
	end)
end

----------------------------------------------------------------
-- janela
----------------------------------------------------------------
local tela = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 400)
local LARG = math.min(480, tela.X - 20)
local ALT = math.min(380, tela.Y - 70)

local botao = novo("TextButton", {
	Name = "Abrir", Size = UDim2.fromOffset(110, 34), Position = UDim2.new(0.5, -55, 0, 40),
	BackgroundColor3 = Color3.fromRGB(20, 26, 70), BorderSizePixel = 0, AutoButtonColor = false,
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = "Cria Script",
}, gui)
arredonda(botao, 17)
novo("UIStroke", { Color = Color3.fromRGB(60, 80, 200), Thickness = 1.5 }, botao)

local janela = novo("Frame", {
	Name = "Janela", Size = UDim2.fromOffset(LARG, ALT),
	Position = UDim2.new(0.5, -LARG / 2, 0.5, -ALT / 2),
	BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false,
}, gui)
arredonda(janela, 18)
novo("UIStroke", { Color = Color3.fromRGB(40, 48, 110), Thickness = 1.5 }, janela)

local topo = novo("Frame", {
	Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Color3.fromRGB(10, 12, 28), BorderSizePixel = 0,
}, janela)
arredonda(topo, 18)
novo("Frame", { -- esconde os cantos de baixo do topo
	Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18),
	BackgroundColor3 = Color3.fromRGB(10, 12, 28), BorderSizePixel = 0,
}, topo)
novo("TextLabel", {
	Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "Cria Script",
}, topo)
local fechar = novo("TextButton", {
	Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -34, 0, 4),
	BackgroundColor3 = Color3.fromRGB(150, 30, 40), BorderSizePixel = 0, AutoButtonColor = true,
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = "X",
}, topo)
arredonda(fechar, 14)

arrastavel(topo, janela)
arrastavel(botao, botao, function() janela.Visible = not janela.Visible end)
ligar(fechar.MouseButton1Click, function() janela.Visible = false end)

-- chat
local chat = novo("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -36 - 150), Position = UDim2.fromOffset(8, 40),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, janela)
novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, chat)

-- caixa de entrada (igual ao da foto)
local entrada = novo("Frame", {
	Size = UDim2.new(1, -16, 0, 140), Position = UDim2.new(0, 8, 1, -148),
	BackgroundColor3 = Color3.fromRGB(4, 4, 8), BorderSizePixel = 0,
}, janela)
arredonda(entrada, 16)
novo("UIStroke", { Color = Color3.fromRGB(30, 36, 80), Thickness = 1 }, entrada)

local caixa = novo("TextBox", {
	Size = UDim2.new(1, -24, 1, -64), Position = UDim2.fromOffset(12, 8), BackgroundTransparency = 1,
	Font = Enum.Font.Gotham, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
	PlaceholderText = "O que você quer gerar?", PlaceholderColor3 = Color3.fromRGB(120, 125, 150),
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true, ClearTextOnFocus = false, MultiLine = true, Text = "",
}, entrada)

local function pilula(texto, x, larg, cor)
	local b = novo("TextButton", {
		Size = UDim2.fromOffset(larg, 38), Position = UDim2.new(0, x, 1, -48),
		BackgroundColor3 = cor or Color3.fromRGB(14, 16, 34), BorderSizePixel = 0, AutoButtonColor = true,
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = texto,
	}, entrada)
	arredonda(b, 19)
	novo("UIStroke", { Color = Color3.fromRGB(36, 42, 90), Thickness = 1 }, b)
	return b
end

local bScan = pilula("⟳", 10, 44)
local bModelo = pilula("✦ Auto  ▾", 58, 104)
local bChave = pilula("● Sem chave", 168, 118)
local bEnviar = novo("TextButton", {
	Size = UDim2.fromOffset(42, 42), Position = UDim2.new(1, -52, 1, -50),
	BackgroundColor3 = Color3.fromRGB(26, 44, 170), BorderSizePixel = 0, AutoButtonColor = true,
	Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), Text = "➤",
}, entrada)
arredonda(bEnviar, 21)

local function pintarChave()
	if CHAVE ~= "" then
		bChave.Text = "● Conectado"
		bChave.TextColor3 = Color3.fromRGB(70, 220, 130)
	else
		bChave.Text = "● Sem chave"
		bChave.TextColor3 = Color3.fromRGB(240, 90, 90)
	end
end
pintarChave()

-- menu de modelo
local menuModelo = novo("Frame", {
	Size = UDim2.fromOffset(120, #MODELOS * 32 + 8), Position = UDim2.new(0, 58, 0, -(#MODELOS * 32 + 12)),
	BackgroundColor3 = Color3.fromRGB(14, 16, 34), BorderSizePixel = 0, Visible = false, ZIndex = 5,
}, entrada)
arredonda(menuModelo, 12)
for i, m in ipairs(MODELOS) do
	local o = novo("TextButton", {
		Size = UDim2.new(1, -8, 0, 28), Position = UDim2.fromOffset(4, 4 + (i - 1) * 32),
		BackgroundColor3 = Color3.fromRGB(26, 30, 60), BorderSizePixel = 0, ZIndex = 6,
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = m.nome,
	}, menuModelo)
	arredonda(o, 8)
	ligar(o.MouseButton1Click, function()
		modelo = m
		bModelo.Text = "✦ " .. m.nome .. "  ▾"
		menuModelo.Visible = false
	end)
end
ligar(bModelo.MouseButton1Click, function() menuModelo.Visible = not menuModelo.Visible end)

-- caixa da chave
local painelChave = novo("Frame", {
	Size = UDim2.new(1, -24, 0, 92), Position = UDim2.new(0, 12, 0.5, -46),
	BackgroundColor3 = Color3.fromRGB(12, 14, 30), BorderSizePixel = 0, Visible = false, ZIndex = 10,
}, janela)
arredonda(painelChave, 14)
novo("UIStroke", { Color = Color3.fromRGB(60, 80, 200), Thickness = 1.5 }, painelChave)
novo("TextLabel", {
	Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1, ZIndex = 11,
	Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(200, 205, 230),
	TextXAlignment = Enum.TextXAlignment.Left, Text = "Chave da API do Gemini (Google AI Studio)",
}, painelChave)
local campoChave = novo("TextBox", {
	Size = UDim2.new(1, -92, 0, 34), Position = UDim2.fromOffset(8, 40), BackgroundColor3 = Color3.fromRGB(4, 4, 8),
	BorderSizePixel = 0, ZIndex = 11, Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
	PlaceholderText = "cole aqui", Text = "", ClearTextOnFocus = false,
}, painelChave)
arredonda(campoChave, 8)
local salvar = novo("TextButton", {
	Size = UDim2.fromOffset(70, 34), Position = UDim2.new(1, -78, 0, 40), BackgroundColor3 = Color3.fromRGB(26, 44, 170),
	BorderSizePixel = 0, ZIndex = 11, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = "Salvar",
}, painelChave)
arredonda(salvar, 8)
ligar(bChave.MouseButton1Click, function() painelChave.Visible = not painelChave.Visible end)
ligar(salvar.MouseButton1Click, function()
	CHAVE = campoChave.Text:gsub("%s", "")
	pcall(function() if writefile then writefile(ARQ_CHAVE, CHAVE) end end)
	campoChave.Text = ""
	painelChave.Visible = false
	pintarChave()
end)

----------------------------------------------------------------
-- bolhas de chat
----------------------------------------------------------------
local ordem = 0
local function bolha(autor, texto, cor)
	ordem = ordem + 1
	local f = novo("Frame", {
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = ordem,
		BackgroundColor3 = cor or (autor == "voce" and Color3.fromRGB(22, 34, 110) or Color3.fromRGB(16, 18, 36)),
		BorderSizePixel = 0,
	}, chat)
	arredonda(f, 12)
	novo("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, f)
	novo("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	local t = novo("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.fromRGB(230, 232, 245), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Text = texto, LayoutOrder = 1,
	}, f)
	task.defer(function()
		chat.CanvasPosition = Vector2.new(0, 1e6)
	end)
	return f, t
end

local function botaoNaBolha(pai, texto, ordemb, fn)
	local b = novo("TextButton", {
		Size = UDim2.fromOffset(86, 28), BackgroundColor3 = Color3.fromRGB(26, 44, 170), BorderSizePixel = 0,
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Text = texto,
		LayoutOrder = ordemb,
	}, pai)
	arredonda(b, 8)
	ligar(b.MouseButton1Click, fn)
	return b
end

----------------------------------------------------------------
-- ANÁLISE DO JOGO
----------------------------------------------------------------
local function caminho(i)
	local p, x = i.Name, i.Parent
	while x and x ~= game do p = x.Name .. "." .. p; x = x.Parent end
	return "game." .. p
end

local function analisarJogo()
	local t, total = {}, 0
	local function add(s)
		if total < 15000 then t[#t + 1] = s; total = total + #s + 1 end
	end

	local nomeJogo = "?"
	pcall(function() nomeJogo = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
	add(("JOGO: %s | PlaceId: %d | GameId: %d"):format(nomeJogo, game.PlaceId, game.GameId))
	add(("JOGADOR: %s | Jogadores no servidor: %d"):format(lp.Name, #Players:GetPlayers()))

	pcall(function()
		local ls = lp:FindFirstChild("leaderstats")
		if ls then
			local v = {}
			for _, x in ipairs(ls:GetChildren()) do
				if x:IsA("ValueBase") then v[#v + 1] = x.Name .. "=" .. tostring(x.Value) end
			end
			add("LEADERSTATS: " .. table.concat(v, ", "))
		end
	end)

	local function arvore(raiz, maxProf, maxFilhos)
		local function rec(o, prof, pre)
			local filhos = o:GetChildren()
			local mostrados = 0
			for _, c in ipairs(filhos) do
				if mostrados >= maxFilhos then
					add(pre .. ("… +%d itens"):format(#filhos - mostrados))
					break
				end
				add(pre .. c.ClassName .. " " .. c.Name)
				mostrados = mostrados + 1
				if prof < maxProf and #c:GetChildren() > 0 and not c:IsA("Terrain") then
					rec(c, prof + 1, pre .. "  ")
				end
			end
		end
		add("--- " .. raiz.Name .. " ---")
		rec(raiz, 1, "  ")
	end
	pcall(arvore, workspace, 2, 22)
	pcall(arvore, game:GetService("ReplicatedStorage"), 2, 30)
	pcall(arvore, game:GetService("StarterPack"), 1, 15)

	-- remotes
	local rem, n = {}, 0
	for _, svc in ipairs({ game:GetService("ReplicatedStorage"), workspace, game:GetService("ReplicatedFirst"), lp }) do
		pcall(function()
			for _, d in ipairs(svc:GetDescendants()) do
				if n < 90 and (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) then
					rem[#rem + 1] = d.ClassName .. " " .. caminho(d)
					n = n + 1
				end
			end
		end)
	end
	add("--- REMOTES (" .. #rem .. ") ---")
	for _, r in ipairs(rem) do add("  " .. r) end

	-- interface do jogo (sem a minha)
	add("--- INTERFACE (PlayerGui) ---")
	pcall(function()
		for _, sg in ipairs(lp.PlayerGui:GetChildren()) do
			if sg:IsA("ScreenGui") and sg ~= gui then
				local textos, k = {}, 0
				for _, d in ipairs(sg:GetDescendants()) do
					if k < 14 and (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text ~= "" and #d.Text < 40 then
						textos[#textos + 1] = d.Name .. "='" .. d.Text .. "'"
						k = k + 1
					end
				end
				add(("  ScreenGui %s (%s): %s"):format(sg.Name, sg.Enabled and "ativa" or "desativada", table.concat(textos, ", ")))
			end
		end
	end)

	-- ferramentas
	pcall(function()
		local ts = {}
		for _, x in ipairs(lp.Backpack:GetChildren()) do ts[#ts + 1] = x.Name end
		if lp.Character then
			for _, x in ipairs(lp.Character:GetChildren()) do
				if x:IsA("Tool") then ts[#ts + 1] = x.Name .. "(equipada)" end
			end
		end
		add("--- TOOLS: " .. table.concat(ts, ", "))
	end)

	-- scripts locais visíveis
	pcall(function()
		local ls, k = {}, 0
		for _, d in ipairs(game:GetDescendants()) do
			if k < 40 and d:IsA("LocalScript") and d.Parent ~= gui and not d:IsDescendantOf(CoreGui) then
				ls[#ls + 1] = caminho(d)
				k = k + 1
			end
		end
		add("--- LOCALSCRIPTS: " .. table.concat(ls, " | "))
	end)

	return table.concat(t, "\n")
end

----------------------------------------------------------------
-- IA
----------------------------------------------------------------
local function sistema()
	return [[Você é o "Cria Script", assistente que escreve scripts Lua para executores de Roblox (client-side) e responde no idioma do usuário.
Regras:
- Entregue UM único bloco ```lua com o script completo, pronto pra executar. Fora do bloco, no máximo 2 frases.
- Se o usuário pedir menu/UI: crie uma UI própria no estilo escuro, ARRASTÁVEL (mouse e toque) e com botão X que fecha e desliga tudo (desconecte conexões, pare loops). Parent em (gethui and gethui()) or game:GetService("CoreGui").
- Use SOMENTE caminhos e remotes que aparecem na análise do jogo abaixo. Se precisar de algo que não aparece, procure em tempo de execução com FindFirstChild/WaitForChild com timeout e pcall, e avise o usuário na UI se não achar.
- Nunca faça loops sem task.wait. Proteja chamadas de remote com pcall. Não use funções que não existam em executores comuns sem checar (ex.: if firesignal then).
- Se o pedido for ambíguo, escolha o mais provável e diga a suposição em uma frase.
- Se receber um erro de execução, devolva o script inteiro corrigido.

ANÁLISE DO JOGO ATUAL:
]] .. resumo
end

local function chamarIA()
	if CHAVE == "" then return nil, "Cole sua chave do Gemini no botão 'Sem chave'." end
	if not requisicao then return nil, "Seu executor não tem request/http_request." end
	local contents = {}
	for _, m in ipairs(historico) do
		contents[#contents + 1] = {
			role = (m.role == "assistant") and "model" or "user",
			parts = { { text = m.content } },
		}
	end
	local corpo = HttpService:JSONEncode({
		systemInstruction = { parts = { { text = sistema() } } },
		contents = contents,
		generationConfig = { maxOutputTokens = 8192, temperature = 0.4 },
	})
	local ok, r = pcall(requisicao, {
		Url = "https://generativelanguage.googleapis.com/v1beta/models/" .. modelo.id .. ":generateContent",
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json", ["x-goog-api-key"] = CHAVE },
		Body = corpo,
	})
	if not ok then return nil, "Falha na requisição: " .. tostring(r) end
	local okd, d = pcall(function() return HttpService:JSONDecode(r.Body) end)
	if not okd then return nil, "Resposta inválida (HTTP " .. tostring(r.StatusCode) .. ")" end
	if d.error then return nil, tostring(d.error.message or d.error.status) end
	local partes = {}
	local cand = d.candidates and d.candidates[1]
	if cand and cand.content and cand.content.parts then
		for _, p in ipairs(cand.content.parts) do
			if p.text and not p.thought then partes[#partes + 1] = p.text end
		end
	end
	if #partes == 0 then
		return nil, "O Gemini não devolveu texto (" .. tostring(cand and cand.finishReason or "bloqueado") .. ")."
	end
	return table.concat(partes, "\n")
end

local function extrairCodigo(texto)
	local c = texto:match("```[Ll]ua%s*\n(.-)```") or texto:match("```%s*\n(.-)```")
	local fala = texto:gsub("```[Ll]ua%s*\n.-```", ""):gsub("```%s*\n.-```", "")
	return c, (fala:gsub("^%s+", ""):gsub("%s+$", ""))
end

----------------------------------------------------------------
-- executar / testar
----------------------------------------------------------------
local function executar(codigo)
	local erros = {}
	local con = LogService.MessageOut:Connect(function(msg, tipo)
		if tipo == Enum.MessageType.MessageError then erros[#erros + 1] = msg end
	end)
	local f, e = loadstring(codigo)
	if not f then con:Disconnect(); return false, "Erro de sintaxe: " .. tostring(e) end
	local ok, e2 = pcall(f)
	task.wait(2.5)
	con:Disconnect()
	if not ok then return false, "Erro ao executar: " .. tostring(e2) end
	if #erros > 0 then
		return false, "Erros no console:\n" .. table.concat(erros, "\n", 1, math.min(#erros, 5))
	end
	return true
end

local function copiar(txt)
	local ok = pcall(function() setclipboard(txt) end)
	if not ok then print(txt) end
	return ok
end

local enviar

local function mostrarResposta(texto, tentativa)
	local codigo, fala = extrairCodigo(texto)
	local f, t = bolha("ia", (fala ~= "" and fala) or (codigo and "Script pronto:" or texto))
	if not codigo then return end

	local linhas, n = {}, 0
	for l in (codigo .. "\n"):gmatch("(.-)\n") do
		n = n + 1
		if n <= 14 then linhas[#linhas + 1] = l end
	end
	local pre = table.concat(linhas, "\n") .. (n > 14 and ("\n… (" .. (n - 14) .. " linhas a mais)") or "")
	novo("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(4, 4, 10),
		BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 11, TextColor3 = Color3.fromRGB(150, 220, 170),
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = pre, LayoutOrder = 2,
	}, f)

	local linhaB = novo("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = 3 }, f)
	novo("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, linhaB)
	local estado = novo("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.fromRGB(200, 205, 230), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "", LayoutOrder = 4,
	}, f)

	local function rodar(auto, tent)
		estado.Text = "Testando no jogo…"
		task.spawn(function()
			local ok, err = executar(codigo)
			if ok then
				estado.Text = "✓ Rodou sem erros"
				estado.TextColor3 = Color3.fromRGB(70, 220, 130)
			else
				estado.Text = "✗ " .. err
				estado.TextColor3 = Color3.fromRGB(240, 100, 100)
				if auto and tent < 2 and autoTestar then
					enviar("Esse script deu erro. Corrija e mande o script completo:\n" .. err, tent + 1, true)
				end
			end
		end)
	end

	botaoNaBolha(linhaB, "Executar", 0, function() rodar(false, 0) end)
	botaoNaBolha(linhaB, "Copiar", 1, function()
		estado.Text = copiar(codigo) and "Copiado!" or "Sem clipboard — veja o console (F9)"
	end)
	botaoNaBolha(linhaB, "Salvar", 2, function()
		if not writefile then
			estado.Text = "Seu executor não tem writefile"
			return
		end
		local nome = "script_" .. os.date("%d%m_%H%M%S") .. ".lua"
		local ok, err = pcall(function()
			if makefolder and isfolder and not isfolder("CriaScript") then makefolder("CriaScript") end
			writefile("CriaScript/" .. nome, "-- Gerado pelo Cria Script\n" .. codigo)
		end)
		if ok then
			estado.Text = "💾 Salvo em workspace/CriaScript/" .. nome
			estado.TextColor3 = Color3.fromRGB(70, 220, 130)
		else
			estado.Text = "Não consegui salvar: " .. tostring(err)
			estado.TextColor3 = Color3.fromRGB(240, 100, 100)
		end
	end)
	botaoNaBolha(linhaB, autoTestar and "Auto: ON" or "Auto: OFF", 3, function(...) end).Name = "AutoBtn"
	local ab = linhaB:FindFirstChild("AutoBtn")
	if ab then
		ligar(ab.MouseButton1Click, function()
			autoTestar = not autoTestar
			ab.Text = autoTestar and "Auto: ON" or "Auto: OFF"
		end)
	end

	if autoTestar then rodar(true, tentativa or 0) end
end

function enviar(texto, tentativa, interno)
	if ocupado then return end
	if not interno then bolha("voce", texto) end
	if interno then bolha("ia", "Corrigindo o erro (tentativa " .. tentativa .. ")…", Color3.fromRGB(40, 30, 14)) end
	table.insert(historico, { role = "user", content = texto })
	ocupado = true
	local _, pens = bolha("ia", "Pensando…", Color3.fromRGB(12, 14, 28))
	task.spawn(function()
		local resp, erro = chamarIA()
		ocupado = false
		pens.Parent.Parent = nil
		if not resp then
			table.remove(historico)
			bolha("ia", "⚠ " .. tostring(erro), Color3.fromRGB(70, 20, 24))
			return
		end
		table.insert(historico, { role = "assistant", content = resp })
		mostrarResposta(resp, tentativa or 0)
	end)
end

----------------------------------------------------------------
-- ligações finais
----------------------------------------------------------------
local function escanear()
	local _, t = bolha("ia", "Analisando o jogo…", Color3.fromRGB(12, 14, 28))
	task.spawn(function()
		local ok, r = pcall(analisarJogo)
		resumo = ok and r or ("falha na análise: " .. tostring(r))
		local n = select(2, resumo:gsub("\n", "\n")) + 1
		t.Text = ("Jogo analisado (%d linhas de contexto). Pode pedir seu script!"):format(n)
	end)
end

ligar(bScan.MouseButton1Click, escanear)
ligar(bEnviar.MouseButton1Click, function()
	local txt = caixa.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if txt == "" then return end
	caixa.Text = ""
	enviar(txt, 0, false)
end)

bolha("ia", "Oi! Eu sou o Cria Script. Eu analiso o jogo em que você está e crio o script ou menu que você pedir, testando direto aqui. Cole sua chave da API no botão vermelho pra começar.")
escanear()
