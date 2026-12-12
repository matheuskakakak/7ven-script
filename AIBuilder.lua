--[[
  AI BUILDER para Delta Executor (Gemini API)

  LIMITAÇÕES REAIS:
  * Tudo é criado só no SEU cliente: outros jogadores não veem e nada é salvo.
  * Um executor não tem acesso ao editor do Studio / Studio Lite.
  * Sistemas de servidor (DataStore, dinheiro real, multiplayer) não funcionam daqui.
  * Animações de personagem são procedurais (Motor6D), não são assets publicados.
  * Sua chave está neste arquivo: NÃO compartilhe.
]]

local CHAVE_PADRAO = "AQ.Ab8RN6KlsXc9_oOfsWxkxkgNhc2ArJslu5gvWWIFgbid4BpfRQ"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.AIBuilderFechar then pcall(env.AIBuilderFechar) end

local requestFn = (syn and syn.request) or http_request or request or (http and http.request)

---------------------------------------------------------------- API
local BASE = "https://generativelanguage.googleapis.com/v1beta/"
local PREFERENCIA = { "gemini-4-hydrogen", "gemini-3.8-flash", "gemini-3.6-flash", "gemini-3.5-flash-lite", "gemini-flash-latest" }
local estado = {
	chave = env.AIBuilderChave or CHAVE_PADRAO,
	conectado = false, modelo = PREFERENCIA[1], modelos = {},
	nivel = "low", ocupado = false, cancelar = false,
}
local historico, tarefas, ultimoCodigo = {}, {}, {}
local conexoesUI = {}

local function api(metodo, caminho, corpo)
	if not requestFn then return false, "Este executor não tem função de requisição HTTP.", 0 end
	local opcoes = {
		Url = BASE .. caminho, Method = metodo,
		Headers = { ["x-goog-api-key"] = estado.chave, ["Content-Type"] = "application/json" },
	}
	if corpo then opcoes.Body = HttpService:JSONEncode(corpo) end
	local ok, res = pcall(requestFn, opcoes)
	if not ok then return false, "Falha de rede: " .. tostring(res), 0 end
	local status = res.StatusCode or res.status_code or 0
	local okJson, dados = pcall(HttpService.JSONDecode, HttpService, res.Body or "")
	if status ~= 200 then
		local msg = okJson and dados.error and dados.error.message or "resposta inválida"
		return false, "Erro " .. status .. ": " .. msg, status
	end
	if not okJson then return false, "A API devolveu um JSON inválido.", status end
	return true, dados, status
end

local function conectar(chave)
	estado.chave = (chave:gsub("%s+", ""))
	if estado.chave == "" then return false, "Cole uma chave." end
	local ok, dados = api("GET", "models?pageSize=200")
	if not ok then return false, dados end
	local disponiveis = {}
	for _, m in ipairs(dados.models or {}) do
		local metodos = m.supportedGenerationMethods
		if not metodos or table.find(metodos, "generateContent") then
			disponiveis[(m.name:gsub("^models/", ""))] = true
		end
	end
	estado.modelos = {}
	for _, nome in ipairs(PREFERENCIA) do
		if disponiveis[nome] then table.insert(estado.modelos, nome) end
	end
	if #estado.modelos == 0 then return false, "Nenhum modelo compatível liberado para essa chave." end
	estado.modelo = estado.modelos[1]
	estado.conectado = true
	env.AIBuilderChave = estado.chave
	return true
end

local function gerar(sistema, conteudos, querJson)
	local modelo, semNivel, erro = estado.modelo, false, "sem resposta"
	for tentativa = 1, 5 do
		local config = { maxOutputTokens = 32768 }
		if not semNivel then config.thinkingConfig = { thinkingLevel = estado.nivel } end
		if querJson then config.responseMimeType = "application/json" end
		local ok, dados, status = api("POST", "models/" .. modelo .. ":generateContent", {
			systemInstruction = { parts = { { text = sistema } } },
			contents = conteudos,
			generationConfig = config,
		})
		if ok then
			local cand = dados.candidates and dados.candidates[1]
			local texto = ""
			if cand and cand.content then
				for _, p in ipairs(cand.content.parts or {}) do
					if p.text and not p.thought then texto = texto .. p.text end
				end
			end
			if cand and cand.finishReason == "MAX_TOKENS" then
				return nil, "A resposta ficou grande demais. Peça em partes menores."
			end
			if texto == "" then return nil, "A IA não retornou texto (pedido bloqueado ou vazio)." end
			return texto
		end
		erro = dados
		if status == 400 and tostring(dados):lower():find("thinking") then
			semNivel = true
		elseif status == 429 or status >= 500 then
			-- limite de uso ou servidor cheio: troca de modelo e espera
			modelo = estado.modelos[(table.find(estado.modelos, modelo) or 0) % #estado.modelos + 1]
			task.wait(5 * tentativa)
		elseif (status == 400 or status == 403 or status == 404) and #estado.modelos > 1 then
			-- modelo indisponível para esta chave: passa para o próximo
			modelo = estado.modelos[(table.find(estado.modelos, modelo) or 0) % #estado.modelos + 1]
		else
			break
		end
		if estado.cancelar then break end
	end
	return nil, erro
end

---------------------------------------------------------------- BIBLIOTECA DE CONSTRUÇÃO
-- Fica em texto para poder ser copiada junto com o código exportado.
local FONTE_LIB = [==[
local function criarB(ROOT, GUI, conexoes)
	local RunService = game:GetService("RunService")
	local TweenService = game:GetService("TweenService")
	local Players = game:GetService("Players")
	local B, total = {}, 0
	local rng = Random.new()

	local function contar()
		total = total + 1
		if total > 4000 then error("Limite de 4000 peças por etapa") end
		if total % 60 == 0 then task.wait() end
	end

	function B.new(classe, pai, props)
		local o = Instance.new(classe)
		for k, v in pairs(props or {}) do o[k] = v end
		o.Parent = pai
		return o
	end
	function B.model(nome, pai)
		return B.new("Model", pai or ROOT, { Name = nome })
	end
	function B.part(pai, nome, tamanho, cf, cor, material, props, classe)
		contar()
		local p = Instance.new(classe or "Part")
		p.Name, p.Anchored, p.Size, p.CFrame = nome, true, tamanho, cf
		p.Color = cor or Color3.fromRGB(200, 200, 200)
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in pairs(props or {}) do p[k] = v end
		p.Parent = pai or ROOT
		return p
	end
	function B.wedge(pai, nome, tamanho, cf, cor, material, props)
		return B.part(pai, nome, tamanho, cf, cor, material, props, "WedgePart")
	end
	-- cilindro vertical; cf = centro
	function B.cylinder(pai, nome, diametro, altura, cf, cor, material)
		return B.part(pai, nome, Vector3.new(altura, diametro, diametro),
			cf * CFrame.Angles(0, 0, math.rad(90)), cor, material, { Shape = Enum.PartType.Cylinder })
	end
	function B.ball(pai, nome, diametro, cf, cor, material)
		return B.part(pai, nome, Vector3.new(diametro, diametro, diametro), cf, cor, material,
			{ Shape = Enum.PartType.Ball })
	end
	-- viga entre dois pontos (Vector3)
	function B.beam(pai, nome, a, b, espessura, cor, material)
		local d = (b - a).Magnitude
		return B.part(pai, nome, Vector3.new(espessura, espessura, d),
			CFrame.lookAt((a + b) / 2, b), cor, material)
	end
	function B.light(parte, alcance, brilho, cor)
		return B.new("PointLight", parte, { Range = alcance or 16, Brightness = brilho or 1.5,
			Color = cor or Color3.fromRGB(255, 220, 170) })
	end

	local branco = Color3.fromRGB(235, 232, 225)
	local function janela(pai, cf, w, h, e)
		local m = B.model("Janela", pai)
		B.part(m, "Vidro", Vector3.new(w, h, 0.15), cf, Color3.fromRGB(160, 205, 230),
			Enum.Material.Glass, { Transparency = 0.45 })
		for _, s in ipairs({ -1, 1 }) do
			B.part(m, "Lateral", Vector3.new(0.3, h, e + 0.3), cf * CFrame.new(s * (w / 2 - 0.15), 0, 0), branco)
			B.part(m, "Travessa", Vector3.new(w, 0.3, e + 0.3), cf * CFrame.new(0, s * (h / 2 - 0.15), 0), branco)
		end
		B.part(m, "Divisor", Vector3.new(0.15, h, 0.3), cf, branco)
		B.part(m, "Peitoril", Vector3.new(w + 0.6, 0.25, e + 0.8), cf * CFrame.new(0, -h / 2, 0), branco, Enum.Material.Marble)
	end
	local function porta(pai, cf, w, h, e)
		local m = B.model("Porta", pai)
		local madeira = Color3.fromRGB(105, 66, 40)
		B.part(m, "Folha", Vector3.new(w - 0.4, h - 0.2, 0.35), cf * CFrame.new(0, -0.1, 0), madeira, Enum.Material.WoodPlanks)
		for _, s in ipairs({ -1, 1 }) do
			B.part(m, "Batente", Vector3.new(0.25, h, e + 0.3), cf * CFrame.new(s * (w / 2 - 0.125), 0, 0), branco)
			B.ball(m, "Maçaneta", 0.35, cf * CFrame.new(w / 2 - 0.8, -0.3, s * 0.35),
				Color3.fromRGB(210, 170, 80), Enum.Material.Metal)
		end
		B.part(m, "Verga", Vector3.new(w, 0.25, e + 0.3), cf * CFrame.new(0, h / 2 - 0.125, 0), branco)
	end

	-- parede com vãos. cfBase = centro da BASE; X = largura.
	-- aberturas = { {x=deslocamento do centro, y=altura da base, w=, h=, tipo="janela"|"porta"|"vao"} }
	function B.wall(pai, nome, cfBase, largura, altura, espessura, cor, material, aberturas)
		local m = B.model(nome, pai)
		aberturas = aberturas or {}
		local cortes = { -largura / 2, largura / 2 }
		for _, a in ipairs(aberturas) do
			table.insert(cortes, math.clamp(a.x - a.w / 2, -largura / 2, largura / 2))
			table.insert(cortes, math.clamp(a.x + a.w / 2, -largura / 2, largura / 2))
		end
		table.sort(cortes)
		local function bloco(x1, x2, y1, y2)
			if x2 - x1 < 0.05 or y2 - y1 < 0.05 then return end
			B.part(m, "Parede", Vector3.new(x2 - x1, y2 - y1, espessura),
				cfBase * CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, 0), cor, material)
		end
		for i = 1, #cortes - 1 do
			local x1, x2, meio = cortes[i], cortes[i + 1], (cortes[i] + cortes[i + 1]) / 2
			local vaos = {}
			for _, a in ipairs(aberturas) do
				if math.abs(meio - a.x) < a.w / 2 then table.insert(vaos, a) end
			end
			table.sort(vaos, function(p, q) return p.y < q.y end)
			local y = 0
			for _, a in ipairs(vaos) do
				bloco(x1, x2, y, a.y)
				y = math.max(y, a.y + a.h)
			end
			bloco(x1, x2, y, altura)
		end
		for _, a in ipairs(aberturas) do
			local cf = cfBase * CFrame.new(a.x, a.y + a.h / 2, 0)
			if a.tipo == "janela" then janela(m, cf, a.w, a.h, espessura)
			elseif a.tipo == "porta" then porta(m, cf, a.w, a.h, espessura) end
		end
		return m
	end

	-- telhado de duas águas. cfBase = centro no topo das paredes
	function B.roof(pai, nome, cfBase, largura, profundidade, altura, cor, material, beiral)
		local m = B.model(nome, pai)
		beiral = beiral or 1.5
		local meia = profundidade / 2 + beiral
		local tam = Vector3.new(largura + beiral * 2, altura, meia)
		material = material or Enum.Material.Slate
		B.wedge(m, "AguaFrente", tam, cfBase * CFrame.new(0, altura / 2, -meia / 2), cor, material)
		B.wedge(m, "AguaFundo", tam, cfBase * CFrame.new(0, altura / 2, meia / 2) * CFrame.Angles(0, math.pi, 0), cor, material)
		B.beam(m, "Cumeeira", (cfBase * CFrame.new(-tam.X / 2, altura, 0)).Position,
			(cfBase * CFrame.new(tam.X / 2, altura, 0)).Position, 0.5, Color3.fromRGB(55, 55, 60), Enum.Material.Metal)
		return m
	end

	function B.stairs(pai, cfBase, largura, altura, profundidade, cor, material)
		local m = B.model("Escada", pai)
		local n = math.max(1, math.ceil(altura / 0.8))
		for i = 1, n do
			local h = altura * i / n
			B.part(m, "Degrau", Vector3.new(largura, h, profundidade / n),
				cfBase * CFrame.new(0, h / 2, -(i - 0.5) * profundidade / n), cor, material)
		end
		return m
	end

	function B.tree(pai, pos, escala)
		local e = escala or 1
		local m = B.model("Arvore", pai)
		local tronco = Color3.fromRGB(92, 64, 42)
		B.cylinder(m, "TroncoBase", 1.8 * e, 5 * e, CFrame.new(pos + Vector3.new(0, 2.5 * e, 0)), tronco, Enum.Material.Wood)
		B.cylinder(m, "TroncoTopo", 1.2 * e, 4 * e, CFrame.new(pos + Vector3.new(0, 7 * e, 0)), tronco, Enum.Material.Wood)
		for i = 1, 5 do
			local ang = i * math.pi * 2 / 5
			local ponta = pos + Vector3.new(math.cos(ang) * 3 * e, rng:NextNumber(8, 10) * e, math.sin(ang) * 3 * e)
			B.beam(m, "Galho", pos + Vector3.new(0, 6 * e, 0), ponta, 0.4 * e, tronco, Enum.Material.Wood)
			B.ball(m, "Folhas", rng:NextNumber(3.5, 5) * e, CFrame.new(ponta),
				Color3.fromRGB(rng:NextInteger(55, 85), rng:NextInteger(125, 165), 60), Enum.Material.Grass)
		end
		B.ball(m, "Copa", 6 * e, CFrame.new(pos + Vector3.new(0, 11 * e, 0)), Color3.fromRGB(70, 145, 62), Enum.Material.Grass)
		return m
	end

	function B.lamp(pai, pos)
		local m = B.model("Poste", pai)
		local metal = Color3.fromRGB(45, 47, 52)
		B.cylinder(m, "Base", 1.4, 0.6, CFrame.new(pos + Vector3.new(0, 0.3, 0)), metal, Enum.Material.Metal)
		B.cylinder(m, "Haste", 0.45, 11, CFrame.new(pos + Vector3.new(0, 6, 0)), metal, Enum.Material.Metal)
		B.cylinder(m, "Tampa", 2, 0.35, CFrame.new(pos + Vector3.new(0, 12.9, 0)), metal, Enum.Material.Metal)
		local lampada = B.ball(m, "Lampada", 1.3, CFrame.new(pos + Vector3.new(0, 12.1, 0)),
			Color3.fromRGB(255, 225, 160), Enum.Material.Neon)
		B.light(lampada, 24, 1.5)
		return m
	end

	-- interface
	function B.round(o, r) B.new("UICorner", o, { CornerRadius = UDim.new(0, r or 10) }) return o end
	function B.stroke(o, cor, t)
		B.new("UIStroke", o, { Color = cor or Color3.fromRGB(90, 90, 110), Thickness = t or 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		return o
	end
	function B.gradient(o, a, b, rot)
		B.new("UIGradient", o, { Color = ColorSequence.new(a, b), Rotation = rot or 90 })
		return o
	end
	function B.tween(o, tempo, props, estilo)
		local t = TweenService:Create(o, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad), props)
		t:Play()
		return t
	end

	-- laço seguro: desligado ao desfazer
	function B.loop(fn)
		local c = RunService.Heartbeat:Connect(fn)
		table.insert(conexoes, c)
		return c
	end
	-- animação procedural do personagem: fn(juntas, tempo). juntas["Right Shoulder"].Transform = CFrame
	function B.animateChar(fn)
		local t = 0
		local c = RunService.PreSimulation:Connect(function(dt)
			t = t + dt
			local ch = Players.LocalPlayer and Players.LocalPlayer.Character
			if not ch then return end
			local juntas = {}
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("Motor6D") then juntas[d.Name] = d end
			end
			fn(juntas, t)
		end)
		table.insert(conexoes, c)
		return c
	end
	return B
end
]==]

local compilar = loadstring
local criarB
do
	local f = compilar and compilar(FONTE_LIB .. "\nreturn criarB")
	criarB = f and f()
end

---------------------------------------------------------------- EXECUÇÃO
local SERVICOS = { TweenService = true, RunService = true, UserInputService = true, Players = true,
	Lighting = true, Debris = true, Workspace = true, SoundService = true, ContextActionService = true }
local PROIBIDO = { "FireServer", "InvokeServer", "HttpGet", "HttpPost", "loadstring", "getfenv",
	"setfenv", "getgenv", "require%s*%(", "Teleport", ":Kick", "writefile", "%.Parent%.Parent%.Parent" }

local function ambiente(pasta, gui, B, origem)
	local amb = {
		B = B, ROOT = pasta, GUI = gui, ORIGEM = origem, workspace = workspace,
		game = { GetService = function(_, nome)
			assert(SERVICOS[nome], "Serviço não permitido: " .. tostring(nome))
			return game:GetService(nome)
		end },
	}
	local globais = {
		math = math, string = string, table = table, task = task, coroutine = coroutine,
		pairs = pairs, ipairs = ipairs, next = next, select = select, unpack = unpack or table.unpack,
		tostring = tostring, tonumber = tonumber, type = type, typeof = typeof, pcall = pcall,
		error = error, assert = assert, print = print, warn = warn, tick = tick, os = os,
		setmetatable = setmetatable, Instance = Instance, Vector3 = Vector3, Vector2 = Vector2,
		CFrame = CFrame, Color3 = Color3, UDim = UDim, UDim2 = UDim2, Enum = Enum, TweenInfo = TweenInfo,
		NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
		ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint,
		NumberRange = NumberRange, RaycastParams = RaycastParams, BrickColor = BrickColor,
		Random = Random, Rect = Rect, Font = Font,
	}
	for k, v in pairs(globais) do amb[k] = v end
	return amb
end

local function executar(codigo, pasta, gui, conexoes, origem)
	for _, p in ipairs(PROIBIDO) do
		if codigo:find(p) then return false, "Código recusado pelo filtro de segurança: " .. p end
	end
	if not (compilar and setfenv and criarB) then return false, "Seu executor não tem loadstring/setfenv." end
	local fn, erroSintaxe = compilar(codigo)
	if not fn then return false, "Erro de sintaxe: " .. tostring(erroSintaxe) end
	setfenv(fn, ambiente(pasta, gui, criarB(pasta, gui, conexoes), origem))
	local ok, erro = pcall(fn)
	return ok, tostring(erro)
end

local function raiz()
	local r = workspace:FindFirstChild("AIBuilder")
	if not r then r = Instance.new("Folder") r.Name = "AIBuilder" r.Parent = workspace end
	return r
end

local function calcularOrigem()
	local ch = player.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then return CFrame.new(0, 0, 0) end
	local frente = hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
	if frente.Magnitude < 0.1 then frente = Vector3.new(0, 0, -1) end
	frente = frente.Unit
	local pos = hrp.Position + frente * 25
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch, raiz() }
	local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -300, 0), params)
	local y = hit and hit.Position.Y or (hrp.Position.Y - 3)
	local base = Vector3.new(pos.X, y, pos.Z)
	return CFrame.lookAt(base, base + frente)
end

local function inventario(origem)
	local linhas = {}
	for _, d in ipairs(raiz():GetDescendants()) do
		if d:IsA("Model") and d.Parent:IsA("Folder") and #linhas < 60 then
			local cf, tam = d:GetBoundingBox()
			local r = origem:PointToObjectSpace(cf.Position)
			table.insert(linhas, string.format("%s em (%.0f,%.0f,%.0f) tamanho (%.0f,%.0f,%.0f) caminho %s",
				d.Name, r.X, r.Y, r.Z, tam.X, tam.Y, tam.Z, d:GetFullName()))
		end
	end
	return #linhas > 0 and table.concat(linhas, "\n") or "(nada criado ainda)"
end

local SISTEMA_PLANO = [[Você é o planejador de um assistente de criação Roblox que roda no cliente.
Responda SOMENTE JSON: {"resposta":"frase curta em português","etapas":["..."]}
etapas vazia = só conversa. Pedido simples = 1 etapa. Pedido grande (mansão, cidade) = 3 a 6 etapas detalhadas,
cada uma com medidas e posições em relação à ORIGEM para se encaixarem.
Limites: nada replica para outros jogadores, não há servidor nem acesso ao Studio. Diga isso se o pedido depender disso.]]

local SISTEMA_CODIGO = [[Você é especialista em Luau. Responda com UM único bloco ```lua```, sem texto fora dele.
Ambiente (já definido, não redeclare):
ROOT = pasta onde criar modelos. GUI = contêiner dentro de um ScreenGui (coloque Frames nele; nunca crie ScreenGui).
ORIGEM = CFrame no chão à frente do jogador; use ORIGEM * CFrame.new(x,y,z); -Z afasta do jogador, então construa em Z<=0.
Funções de B:
B.model(nome,pai) B.part(pai,nome,tam,cf,cor,material,props) B.wedge(...mesmos) B.cylinder(pai,nome,diam,altura,cf,cor,mat)
B.ball(pai,nome,diam,cf,cor,mat) B.beam(pai,nome,pontoA,pontoB,espessura,cor,mat) B.light(parte,alcance,brilho,cor)
B.wall(pai,nome,cfBaseCentro,largura,altura,espessura,cor,mat,{{x=0,y=0,w=5,h=8,tipo="porta"},{x=8,y=3,w=5,h=4,tipo="janela"}})
B.roof(pai,nome,cfTopoCentro,largura,profundidade,altura,cor,mat,beiral) B.stairs(pai,cfBase,largura,altura,prof,cor,mat)
B.tree(pai,posV3,escala) B.lamp(pai,posV3)
B.new(classe,pai,props) B.round(obj,raio) B.stroke(obj,cor,esp) B.gradient(obj,c1,c2,rot) B.tween(obj,seg,props)
B.loop(function(dt) end) B.animateChar(function(juntas,t) end)  -- R6: "Right Shoulder"; R15: "RightShoulder"
Qualidade: detalhes (rodapés, molduras, colunas, telhado, maçanetas, móveis, luzes), proporções reais (porta 4.5x8, pé-direito 12),
paleta coerente e materiais adequados. Não empilhe blocos simples. UI: use Scale, UISizeConstraint, funciona no celular, botões funcionais.
Proibido: remotes, HTTP, loadstring, require, teleporte, IDs de assets inventados. Sem loops while sem task.wait.
Para mudar algo já criado, localize pelo caminho informado e altere ou destrua e recrie.]]

local function extrair(texto)
	return texto:match("```%a*%s*\n(.-)```") or texto
end

local function lembrar(papel, texto)
	table.insert(historico, { role = papel, parts = { { text = texto } } })
	while #historico > 12 do table.remove(historico, 1) end
end

local function comContexto(extra)
	local c = {}
	for _, m in ipairs(historico) do table.insert(c, m) end
	table.insert(c, { role = "user", parts = { { text = extra } } })
	return c
end

local function processar(pedido, falar, status)
	status("Planejando")
	local origem = calcularOrigem()
	local texto, erro = gerar(SISTEMA_PLANO,
		comContexto("Já existe:\n" .. inventario(origem) .. "\n\nPedido: " .. pedido), true)
	if not texto then falar(erro, "erro") return end
	local ok, plano = pcall(HttpService.JSONDecode, HttpService, extrair(texto))
	if not ok or type(plano) ~= "table" then falar("Não entendi o plano. Tente de novo.", "erro") return end
	falar(tostring(plano.resposta or "Certo!"), "ia")
	lembrar("user", pedido)
	local etapas = type(plano.etapas) == "table" and plano.etapas or {}
	if #etapas == 0 then lembrar("model", tostring(plano.resposta)) return end

	local tarefa = { conexoes = {} }
	tarefa.pasta = Instance.new("Folder")
	tarefa.pasta.Name = "Tarefa" .. (#tarefas + 1) .. "_" .. math.floor(os.clock())
	tarefa.pasta.Parent = raiz()
	tarefa.gui = Instance.new("ScreenGui")
	tarefa.gui.Name, tarefa.gui.ResetOnSpawn = "AIBuilderCriacao", false
	tarefa.gui.Parent = player:WaitForChild("PlayerGui")
	table.insert(tarefas, tarefa)
	ultimoCodigo = {}
	local feitas = {}

	for i, etapa in ipairs(etapas) do
		if estado.cancelar then falar("Interrompido.", "info") break end
		local rotulo = "Etapa " .. i .. "/" .. #etapas
		falar(rotulo .. ": " .. tostring(etapa), "info")
		local aviso = ""
		for tentativa = 1, 3 do
			status(rotulo .. (tentativa > 1 and " (corrigindo)" or ""))
			local resposta, falha = gerar(SISTEMA_CODIGO, comContexto(
				"Pedido: " .. pedido .. "\nPlano: " .. table.concat(etapas, " | ") ..
				"\nFaça agora SOMENTE a etapa " .. i .. ": " .. tostring(etapa) ..
				"\nJá existe:\n" .. inventario(origem) .. aviso))
			if not resposta then falar(falha, "erro") break end
			if estado.cancelar then break end
			local codigo = extrair(resposta)
			local pasta = Instance.new("Folder")
			pasta.Name, pasta.Parent = "Etapa" .. i, tarefa.pasta
			local gui = Instance.new("Folder")
			gui.Name, gui.Parent = "Etapa" .. i, tarefa.gui
			local conexoes = {}
			local deuCerto, motivo = executar(codigo, pasta, gui, conexoes, origem)
			if deuCerto then
				for _, c in ipairs(conexoes) do table.insert(tarefa.conexoes, c) end
				table.insert(ultimoCodigo, codigo)
				table.insert(feitas, tostring(etapa))
				local pecas = 0
				for _, d in ipairs(pasta:GetDescendants()) do
					if d:IsA("BasePart") or d:IsA("GuiObject") then pecas = pecas + 1 end
				end
				falar("✔ Etapa " .. i .. " executada (" .. pecas .. " objetos novos).", "info")
				break
			end
			for _, c in ipairs(conexoes) do c:Disconnect() end
			pasta:Destroy()
			gui:Destroy()
			aviso = "\n\nSeu código anterior falhou com: " .. motivo .. "\nCorrija:\n" .. codigo
			if tentativa == 3 then falar("Falhou após 3 tentativas: " .. motivo, "erro") end
		end
	end
	lembrar("model", "Concluído: " .. (#feitas > 0 and table.concat(feitas, "; ") or "nada"))
	falar("Pronto! " .. #feitas .. " de " .. #etapas .. " etapas concluídas.", "ia")
end

local function desfazer()
	local t = table.remove(tarefas)
	if not t then return false end
	for _, c in ipairs(t.conexoes) do c:Disconnect() end
	t.pasta:Destroy()
	t.gui:Destroy()
	lembrar("user", "Desfiz a última criação.")
	return true
end

---------------------------------------------------------------- INTERFACE
local C = {
	fundo = Color3.fromRGB(25, 27, 31), card = Color3.fromRGB(36, 39, 45),
	borda = Color3.fromRGB(62, 66, 75), texto = Color3.fromRGB(240, 241, 245),
	fraco = Color3.fromRGB(150, 155, 168), azul = Color3.fromRGB(51, 95, 255),
	roxo = Color3.fromRGB(160, 92, 255), erro = Color3.fromRGB(120, 40, 48),
}

local function novo(classe, pai, props)
	local o = Instance.new(classe)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = pai
	return o
end
local function redondo(o, r) novo("UICorner", o, { CornerRadius = UDim.new(0, r or 12) }) return o end
local function borda(o, cor, t)
	return novo("UIStroke", o, { Color = cor or C.borda, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function botao(pai, texto, props)
	local b = novo("TextButton", pai, { Text = texto, Font = Enum.Font.BuilderSansBold, TextSize = 16,
		TextColor3 = C.texto, BackgroundColor3 = C.card, AutoButtonColor = true, BorderSizePixel = 0 })
	for k, v in pairs(props or {}) do b[k] = v end
	redondo(b, 10)
	return b
end

local tela = novo("ScreenGui", nil, { Name = "AIBuilderUI", ResetOnSpawn = false, DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
if not pcall(function() tela.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
	tela.Parent = player:WaitForChild("PlayerGui")
end

local base = novo("Frame", tela, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0.94, 0, 0.8, 0), BackgroundTransparency = 1 })
novo("UISizeConstraint", base, { MaxSize = Vector2.new(620, 520) })

-- barra de escrever (embaixo)
local barra = novo("Frame", base, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = C.fundo, BorderSizePixel = 0 })
redondo(barra, 29)
local brilho = borda(barra, Color3.new(1, 1, 1), 2)
local grad = novo("UIGradient", brilho, { Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, C.azul), ColorSequenceKeypoint.new(0.5, C.roxo), ColorSequenceKeypoint.new(1, C.azul) }) })
table.insert(conexoesUI, RunService.RenderStepped:Connect(function(dt)
	grad.Rotation = (grad.Rotation + dt * (estado.ocupado and 220 or 35)) % 360
end))

local abrirChat = botao(barra, "✦", { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(8, 8),
	TextSize = 22, TextColor3 = C.roxo })
redondo(abrirChat, 21)
local caixa = novo("TextBox", barra, { Position = UDim2.fromOffset(60, 6), Size = UDim2.new(1, -116, 1, -12),
	BackgroundTransparency = 1, PlaceholderText = "O que você quer criar?", Text = "", ClearTextOnFocus = false,
	TextColor3 = C.texto, PlaceholderColor3 = C.fraco, Font = Enum.Font.BuilderSans, TextSize = 17,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left })
local enviar = botao(barra, "➤", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(42, 42), BackgroundColor3 = C.azul, TextSize = 20 })
redondo(enviar, 21)

-- sugestões
local chips = novo("ScrollingFrame", base, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -66),
	Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
	AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.X })
novo("UIListLayout", chips, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) })
for _, s in ipairs({ "Crie uma mansão moderna", "Crie um inventário", "HUD de FPS", "Crie uma cidade", "Faça meu personagem dançar" }) do
	local b = botao(chips, "  " .. s .. "  ", { Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 14, Font = Enum.Font.BuilderSans })
	borda(b)
	b.Activated:Connect(function() caixa.Text = s end)
end

-- painel da conversa
local painel = novo("Frame", base, { Size = UDim2.new(1, 0, 1, -108), BackgroundColor3 = C.fundo,
	BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true })
redondo(painel, 18)
borda(painel)
novo("TextLabel", painel, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -150, 0, 46),
	BackgroundTransparency = 1, Text = "✦ Assistente", TextColor3 = C.texto, Font = Enum.Font.BuilderSansBold,
	TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left })
local function botaoTopo(texto, x)
	return botao(painel, texto, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 7), Size = UDim2.fromOffset(32, 32) })
end
local bFechar, bMin, bConfig = botaoTopo("✕", -8), botaoTopo("—", -46), botaoTopo("⚙", -84)

local lista = novo("ScrollingFrame", painel, { Position = UDim2.fromOffset(10, 48), Size = UDim2.new(1, -20, 1, -74),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() })
novo("UIListLayout", lista, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
local indicador = novo("TextLabel", painel, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -4),
	Size = UDim2.new(1, -32, 0, 20), BackgroundTransparency = 1, Text = "", TextColor3 = C.fraco,
	Font = Enum.Font.BuilderSans, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left })

local ordem = 0
local function falar(texto, tipo)
	if not tela.Parent then return end
	ordem = ordem + 1
	local linha = novo("Frame", lista, { Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = ordem })
	local eu = tipo == "eu"
	local m = novo("TextLabel", linha, { AnchorPoint = Vector2.new(eu and 1 or 0, 0),
		Position = UDim2.fromScale(eu and 1 or 0, 0), Size = UDim2.new(eu and 0.82 or 1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(texto), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSans,
		TextSize = tipo == "info" and 14 or 16, TextColor3 = tipo == "info" and C.fraco or C.texto,
		BackgroundColor3 = eu and C.azul or (tipo == "erro" and C.erro or C.card),
		BackgroundTransparency = tipo == "info" and 1 or 0, BorderSizePixel = 0 })
	redondo(m, 12)
	novo("UIPadding", m, { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7),
		PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) })
	task.defer(function() lista.CanvasPosition = Vector2.new(0, 1e6) end)
end

local etapaAtual = ""
local function status(t) etapaAtual = t end
task.spawn(function()
	local n = 0
	while tela.Parent do
		n = n % 3 + 1
		indicador.Text = estado.ocupado and (etapaAtual .. string.rep(" •", n)) or ""
		task.wait(0.35)
	end
end)

-- telas de chave e configurações
local function sobreposicao()
	local f = novo("Frame", painel, { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46),
		BackgroundColor3 = C.fundo, BorderSizePixel = 0, Visible = false, ZIndex = 5, Active = true })
	local s = novo("ScrollingFrame", f, { Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 1, -12),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() })
	novo("UIListLayout", s, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	return f, s
end
local telaChave, sChave = sobreposicao()
local telaConfig, sConfig = sobreposicao()

local avisoChave = novo("TextLabel", sChave, { LayoutOrder = 1, Size = UDim2.new(1, -6, 0, 44), BackgroundTransparency = 1,
	Text = "Cole sua chave da API Gemini", TextWrapped = true, TextColor3 = C.texto, Font = Enum.Font.BuilderSans, TextSize = 16 })
local campoChave = novo("TextBox", sChave, { LayoutOrder = 2, Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C.card,
	Text = "", PlaceholderText = "Chave API", ClearTextOnFocus = false, TextColor3 = C.texto,
	PlaceholderColor3 = C.fraco, Font = Enum.Font.Code, TextSize = 13, ClipsDescendants = true, BorderSizePixel = 0 })
redondo(campoChave, 10)
local bConectar = botao(sChave, "Conectar", { LayoutOrder = 3, Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C.azul })

local conectando = false
local function tentarConectar(chave)
	if conectando then return end
	conectando = true
	bConectar.Text, avisoChave.Text = "Conectando...", "Validando a chave"
	local ok, erro = conectar(chave)
	conectando = false
	bConectar.Text = "Conectar"
	if ok then
		telaChave.Visible = false
		falar("Conectado (" .. estado.modelo .. "). O que vamos criar?\nAs criações aparecem só na sua tela.", "ia")
	else
		estado.conectado = false
		telaChave.Visible, avisoChave.Text = true, erro
	end
end
bConectar.Activated:Connect(function() tentarConectar(campoChave.Text) end)

local function opcao(texto, n, fn)
	local b = botao(sConfig, texto, { LayoutOrder = n, Size = UDim2.new(1, -6, 0, 38) })
	b.Activated:Connect(function() fn(b) end)
	return b
end
local bModelo = opcao("Trocar modelo", 1, function(b)
	if #estado.modelos == 0 then b.Text = "Conecte primeiro" return end
	local i = (table.find(estado.modelos, estado.modelo) or 0) % #estado.modelos + 1
	estado.modelo = estado.modelos[i]
	b.Text = "Modelo: " .. estado.modelo
end)
opcao("Detalhe do raciocínio: low", 2, function(b)
	estado.nivel = ({ low = "medium", medium = "high", high = "low" })[estado.nivel]
	b.Text = "Detalhe do raciocínio: " .. estado.nivel
end)
opcao("Desfazer última criação", 3, function(b)
	if estado.ocupado then b.Text = "Espere terminar" return end
	b.Text = desfazer() and "Desfeito ✔ (toque p/ desfazer outra)" or "Nada para desfazer"
end)
opcao("Apagar todas as criações", 4, function(b)
	if estado.ocupado then b.Text = "Espere terminar" return end
	while desfazer() do end
	local r = workspace:FindFirstChild("AIBuilder")
	if r then r:Destroy() end
	historico = {}
	b.Text = "Tudo apagado ✔"
end)
opcao("Copiar código da última criação", 5, function(b)
	if not setclipboard then b.Text = "Executor sem área de transferência" return end
	if #ultimoCodigo == 0 then b.Text = "Ainda não há código" return end
	local partes = { FONTE_LIB, [[
local ROOT = Instance.new("Folder") ROOT.Name = "AIBuilder" ROOT.Parent = workspace
local lp = game:GetService("Players").LocalPlayer
local GUI = Instance.new("ScreenGui") GUI.ResetOnSpawn = false
GUI.Parent = lp and lp:WaitForChild("PlayerGui") or game:GetService("StarterGui")
local B = criarB(ROOT, GUI, {})
local ORIGEM = CFrame.new(0, 0, 0)]] }
	for _, codigo in ipairs(ultimoCodigo) do table.insert(partes, "do\n" .. codigo .. "\nend") end
	setclipboard(table.concat(partes, "\n"))
	b.Text = "Código copiado ✔"
end)
opcao("Trocar chave API", 6, function()
	telaConfig.Visible, telaChave.Visible = false, true
	campoChave.Text, avisoChave.Text = "", "Cole a nova chave"
end)

bConfig.Activated:Connect(function()
	telaConfig.Visible = not telaConfig.Visible
	bModelo.Text = "Modelo: " .. estado.modelo
end)

local bolha = botao(tela, "✦", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 0.7, 0),
	Size = UDim2.fromOffset(52, 52), BackgroundColor3 = C.azul, TextSize = 26, Visible = false })
redondo(bolha, 26)
bMin.Activated:Connect(function() base.Visible, bolha.Visible = false, true end)
bolha.Activated:Connect(function() base.Visible, bolha.Visible = true, false end)
abrirChat.Activated:Connect(function() painel.Visible = not painel.Visible end)

local function fechar()
	estado.cancelar = true
	for _, c in ipairs(conexoesUI) do c:Disconnect() end
	tela:Destroy()
end
bFechar.Activated:Connect(fechar)
env.AIBuilderFechar = function()
	while desfazer() do end
	fechar()
end

local function mandar()
	if estado.ocupado then
		estado.cancelar, etapaAtual = true, "Parando"
		return
	end
	local pedido = caixa.Text:match("^%s*(.-)%s*$")
	if pedido == "" then return end
	painel.Visible = true
	if not estado.conectado then telaChave.Visible = true return end
	caixa.Text, telaConfig.Visible = "", false
	estado.ocupado, estado.cancelar = true, false
	enviar.Text = "■"
	falar(pedido, "eu")
	task.spawn(function()
		local ok, erro = pcall(processar, pedido, falar, status)
		if not ok then falar("Erro interno: " .. tostring(erro), "erro") end
		estado.ocupado = false
		if tela.Parent then enviar.Text = "➤" end
	end)
end
enviar.Activated:Connect(mandar)
caixa.FocusLost:Connect(function(enter) if enter and not estado.ocupado then mandar() end end)

-- sobe a barra quando o teclado do celular abre
table.insert(conexoesUI, UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"):Connect(function()
	local h = UserInputService.OnScreenKeyboardVisible and UserInputService.OnScreenKeyboardSize.Y or 0
	base.Position = UDim2.new(0.5, 0, 1, -12 - h)
end))

campoChave.Text = estado.chave
task.spawn(tentarConectar, estado.chave)
