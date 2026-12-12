--[[
  IA Studio Lite v2
  Foto: tire um print, renomeie para foto.png ou foto.jpg,
     coloque na pasta Delta/Workspace, toque em Foto e depois em Enviar.
  Corrigir: conserta o último erro.
  Digite "tira tudo" para apagar o que foi criado.
  Comandos: /limpar  /esquecer  /memoria  /furacao
]]

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local LogService = game:GetService("LogService")
local CoreGui = game:GetService("CoreGui")

local MODEL = "claude-sonnet-5-5"
local API_URL = "https://api.anthropic.com/v1/messages"
local GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/"
local GEMINI_MODEL = "gemini-3.5-flash-lite"
local FILE = "IA_StudioLite.json"
local MAX_HISTORY = 20
local MAX_FIXES = 2 -- tentativas automáticas de correção (cada uma gasta API)

local req = (syn and syn.request) or (http and http.request) or http_request or request
if not req then warn("Seu executor não tem função de request.") return end

local host = (gethui and gethui()) or CoreGui
pcall(function()
	local old = host:FindFirstChild("IAStudioLite")
	if old then old:Destroy() end
end)

-- ===== Memória =====
local state = { apiKey = "", history = {}, memory = {} }
pcall(function()
	if isfile and isfile(FILE) then
		local d = HttpService:JSONDecode(readfile(FILE))
		state.apiKey = d.apiKey or ""
		state.history = d.history or {}
		state.memory = d.memory or {}
	end
end)
local function save()
	pcall(function() writefile(FILE, HttpService:JSONEncode(state)) end)
end

-- ===== UI (azul, preto e cinza) =====
local C = {
	bg = Color3.fromRGB(10, 11, 14), panel = Color3.fromRGB(34, 37, 44),
	blue = Color3.fromRGB(37, 110, 235), ai = Color3.fromRGB(46, 50, 60),
	text = Color3.fromRGB(236, 240, 248), sub = Color3.fromRGB(140, 148, 162),
	err = Color3.fromRGB(150, 50, 60),
}
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r or 10) }, p) end
local function pad(p, n)
	local d = UDim.new(0, n)
	new("UIPadding", { PaddingTop = d, PaddingBottom = d, PaddingLeft = d, PaddingRight = d }, p)
end
local function button(text, size, pos, color, parent)
	local b = new("TextButton", { Text = text, Size = size, Position = pos, BackgroundColor3 = color,
		TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0 }, parent)
	corner(b)
	return b
end

local gui = new("ScreenGui", { Name = "IAStudioLite", ResetOnSpawn = false, DisplayOrder = 999 }, host)
local camera = workspace.CurrentCamera
local H = math.min(440, camera.ViewportSize.Y - 70) -- cabe na tela do celular

local main = new("Frame", { Size = UDim2.fromOffset(340, H), Position = UDim2.new(0.5, -170, 0.5, -H / 2),
	BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, gui)
corner(main, 16)
new("UIStroke", { Color = C.blue, Thickness = 1.5 }, main)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(20, 30, 54), C.bg) }, main)

local header = new("TextLabel", { Size = UDim2.new(1, -124, 0, 34), Position = UDim2.fromOffset(12, 4),
	BackgroundTransparency = 1, Text = "IA Studio Lite", Font = Enum.Font.GothamBold, TextSize = 16,
	TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left }, main)
local fixBtn = button("Corrigir", UDim2.fromOffset(64, 28), UDim2.new(1, -108, 0, 7), C.panel, main)
local minBtn = button("–", UDim2.fromOffset(32, 28), UDim2.new(1, -40, 0, 7), C.panel, main)

do -- arrastar
	local drag, startPos, startInput
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag, startPos, startInput = i, main.Position, i.Position
		end
	end)
	local c1 = UIS.InputChanged:Connect(function(i)
		if drag and (i == drag or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - startInput
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	local c2 = UIS.InputEnded:Connect(function(i)
		if i == drag or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = nil end
	end)
	gui.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
end

local body = new("Frame", { Size = UDim2.new(1, -20, 1, -48), Position = UDim2.fromOffset(10, 40),
	BackgroundTransparency = 1 }, main)
local keyBox = new("TextBox", { Size = UDim2.new(1, -64, 0, 28), BackgroundColor3 = C.panel,
	PlaceholderText = "Chave API (Claude ou Gemini)", PlaceholderColor3 = C.sub,
	Text = state.apiKey ~= "" and "••••••••••" or "", TextColor3 = C.text, Font = Enum.Font.Gotham,
	TextSize = 12 }, body)
corner(keyBox, 8)
local keyBtn = button("Salvar", UDim2.fromOffset(58, 28), UDim2.new(1, -58, 0, 0), C.blue, body)

local scroll = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -86), Position = UDim2.fromOffset(0, 34),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y }, body)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

local photoBtn = button("Foto", UDim2.fromOffset(40, 44), UDim2.new(0, 0, 1, -44), C.panel, body)
local input = new("TextBox", { Size = UDim2.new(1, -110, 0, 44), Position = UDim2.new(0, 46, 1, -44),
	BackgroundColor3 = C.panel, PlaceholderText = "Peça qualquer coisa...", PlaceholderColor3 = C.sub,
	Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true,
	MultiLine = true, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top }, body)
corner(input)
pad(input, 6)
local send = button("Enviar", UDim2.fromOffset(58, 44), UDim2.new(1, -58, 1, -44), C.blue, body)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	minBtn.Text = minimized and "+" or "–"
	TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Quint),
		{ Size = UDim2.fromOffset(340, minimized and 44 or H) }):Play()
end)

local order = 0
local function addMessage(text, color, right)
	order += 1
	local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = order }, scroll)
	local b = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = color,
		Text = text:sub(1, 3000), TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 13,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(right and 1 or 0, 0), Position = UDim2.fromScale(right and 1 or 0, 0),
		BackgroundTransparency = 1, TextTransparency = 1 }, wrap)
	corner(b, 12)
	pad(b, 8)
	new("UISizeConstraint", { MaxSize = Vector2.new(260, math.huge) }, b)
	TweenService:Create(b, TweenInfo.new(0.3), { BackgroundTransparency = 0, TextTransparency = 0 }):Play()
	task.delay(0.1, function() scroll.CanvasPosition = Vector2.new(0, 1e6) end)
	return b
end

-- ===== Foto =====
local function base64(data)
	local enc = (crypt and (crypt.base64encode or (crypt.base64 and crypt.base64.encode))) or base64_encode
	if enc then return enc(data) end
	local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local out = {}
	for i = 1, #data, 3 do
		local a, b, c = data:byte(i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		local function ch(shift)
			local x = math.floor(n / 2 ^ shift) % 64 + 1
			return abc:sub(x, x)
		end
		table.insert(out, ch(18) .. ch(12) .. (b and ch(6) or "=") .. (c and ch(0) or "="))
		if i % 30000 == 1 then task.wait() end
	end
	return table.concat(out)
end

local photo
photoBtn.MouseButton1Click:Connect(function()
	for _, name in ipairs({ "foto.png", "foto.jpg", "foto.jpeg" }) do
		if isfile and isfile(name) then
			local raw = readfile(name)
			if #raw > 3500000 then
				addMessage("Foto muito grande. Recorte ou diminua (máx. 3,5 MB).", C.err)
				return
			end
			photo = { mime = raw:sub(1, 4) == "\137PNG" and "image/png" or "image/jpeg", data = base64(raw) }
			photoBtn.BackgroundColor3 = C.blue
			addMessage("Foto " .. name .. " anexada. Escreva e toque em Enviar.", C.panel)
			return
		end
	end
	addMessage("Não achei foto.png/foto.jpg na pasta Delta/Workspace.", C.err)
end)

-- ===== Controle do que foi criado =====
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local created = {}
local function containers()
	return { workspace, player:WaitForChild("PlayerGui"), game:GetService("Lighting"), game:GetService("SoundService") }
end
local function snapshot()
	local set = {}
	for _, c in ipairs(containers()) do
		for _, o in ipairs(c:GetChildren()) do set[o] = true end
	end
	return set
end
local function track(before)
	for o in pairs(snapshot()) do
		if not before[o] and not Players:GetPlayerFromCharacter(o) then created[o] = true end
	end
end
local function removeAll()
	for _, c in ipairs(containers()) do
		for _, o in ipairs(c:GetChildren()) do
			if o.Name:sub(1, 3) == "IA_" then created[o] = true end
		end
	end
	local n = 0
	for o in pairs(created) do
		if o.Parent and pcall(o.Destroy, o) then n += 1 end
	end
	created = {}
	return n
end

-- ===== Ferramentas 3D =====
local IA3D = {}
function IA3D.elipsoide(pai, cf, tamanho, cor, material)
	local p = new("Part", { Anchored = true, CanCollide = false, Size = tamanho, CFrame = cf, Color = cor,
		Material = material or Enum.Material.SmoothPlastic }, pai)
	new("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
	return p
end
-- corpo curvo e liso: pontos = {Vector3,...}, raios = {número,...}
function IA3D.tubo(pai, pontos, raios, cor, material)
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local r1, r2 = raios[i], raios[i + 1]
		local passos = math.clamp(math.ceil((b - a).Magnitude / math.max(math.min(r1, r2) * 0.35, 0.1)), 1, 20)
		for k = 0, passos do
			local t = k / passos
			local d = (r1 + (r2 - r1) * t) * 2
			IA3D.elipsoide(pai, CFrame.new(a:Lerp(b, t)), Vector3.new(d, d, d), cor, material)
		end
	end
end
;(getgenv and getgenv() or _G).IA3D = IA3D

-- ===== Furacão pronto =====
local function tornado()
	local old = workspace:FindFirstChild("IA_furacao")
	if old then old:Destroy() return false end
	local char = game:GetService("Players").LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local center = root and (root.Position + root.CFrame.LookVector * 90 - Vector3.new(0, 3, 0)) or Vector3.new(0, 0, 0)
	local folder = new("Folder", { Name = "IA_furacao" }, workspace)
	local items = {}
	local function part(props)
		props.Anchored, props.CanCollide, props.CanTouch, props.CanQuery = true, false, false, false
		return new("Part", props, folder)
	end
	for layer = 0, 15 do
		local t = layer / 15
		local gray = 75 + t * 70
		for k = 1, 3 do
			local p = part({ Size = Vector3.new(1, 1, 1), Transparency = 1 })
			new("ParticleEmitter", {
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Color = ColorSequence.new(Color3.fromRGB(gray, gray, gray + 8)),
				Size = NumberSequence.new(4 + t * 14),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 1) }),
				Lifetime = NumberRange.new(0.8, 1.3), Rate = 10, Speed = NumberRange.new(1, 3),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
				LightInfluence = 1,
			}, p)
			table.insert(items, { p = p, r = 3 + t ^ 1.6 * 28, y = t * 75, a = k * 2.094 + layer * 0.6,
				w = 5 - t * 3, t = t })
		end
	end
	for _ = 1, 60 do
		local t = math.random() ^ 2
		local p = part({ Size = Vector3.new(math.random(5, 25), math.random(3, 12), math.random(5, 20)) / 10,
			Color = Color3.fromRGB(95, 75, 55), Material = Enum.Material.Wood })
		table.insert(items, { p = p, r = 6 + t * 34 + math.random(0, 6), y = t * 60 + 1, a = math.random() * 6.28,
			w = 2 + math.random() * 2, t = t, spin = true })
	end
	local clock = 0
	local conn
	conn = game:GetService("RunService").Heartbeat:Connect(function(dt)
		if not folder.Parent then conn:Disconnect() return end
		clock += dt
		for _, d in ipairs(items) do
			d.a += d.w * dt
			local sway = Vector3.new(math.sin(clock * 0.8 + d.t * 3), 0, math.cos(clock * 0.6 + d.t * 2)) * d.t * 9
			local cf = CFrame.new(center + sway + Vector3.new(math.cos(d.a) * d.r, d.y, math.sin(d.a) * d.r))
			if d.spin then cf *= CFrame.Angles(clock * 3, d.a, clock * 2) end
			d.p.CFrame = cf
		end
	end)
	return true
end

-- ===== IA =====
local function systemPrompt()
	local mem = #state.memory > 0 and ("\nMemória do usuário:\n- " .. table.concat(state.memory, "\n- ")) or ""
	return [[Você é um programador especialista em Luau dentro do jogo Roblox "Studio Lite" (script de cliente). Responda em português do Brasil, com explicação curta e UM bloco ```lua com o código COMPLETO, que roda na hora. Se for só conversa, sem código.
Antes de responder, planeje e revise: todo if/function/for tem seu end, não há else solto, nada é usado antes de declarado.
Código: até 350 linhas, use WaitForChild e verifique nil.
Sistemas: guarde tudo que criar em uma Folder ou ScreenGui com nome "IA_<projeto>". Ao alterar um projeto, destrua a versão anterior e recrie com as mudanças, mantendo o resto. Desconecte eventos e encerre loops quando o objeto for destruído.
Não use emojis em nenhum texto ou interface.
Nomeie todo objeto de nível mais alto começando com IA_. Se pedirem para tirar algo, destrua por completo.
Modelagem 3D obrigatória: nunca faça bloco simples ou figura plana. Use a biblioteca já disponível IA3D: IA3D.elipsoide(pai, cframe, tamanho, cor, material) e IA3D.tubo(pai, {pontos Vector3}, {raios}, cor, material). Faça corpo, pescoço, cauda e pernas com tubo de raio variável; cabeça, músculos e olhos com elipsoide; dentes, garras e espinhos com tubo afinando até 0.05. Inclua barriga de outra cor e detalhes. Máximo de 600 partes.
Modelagem: Model com PrimaryPart, proporções coerentes, várias partes (Ball, Cylinder, WedgePart), cores e materiais variados, detalhes, WeldConstraint ou posição via PivotTo. Objetos do cliente podem aparecer só para o jogador.
Animação: as peças da IA3D são Anchored; agrupe cabeça, pernas e cauda em Models separados e anime com PivotTo em torno da junta no Heartbeat (ease in/out, antecipação, idle, andar, atacar).
UI: tema coerente, Scale e UISizeConstraint para celular, UICorner, UIStroke, UIPadding, UIListLayout, fonte Gotham, hover e entrada com TweenService.
VFX: combine camadas de ParticleEmitter (texturas rbxasset://textures/particles/smoke_main.dds, fire_main.dds, sparkles_main.dds) com Size, Transparency e Color em sequências, RotSpeed, Drag e LightEmission; use Trail, Beam, PointLight, detritos físicos falsos (Anchored, movidos no Heartbeat) e tremor de câmera leve. Furacão é um funil: fino embaixo, largo em cima, cada altura gira em velocidade diferente e balança. Para celular, mantenha menos de 800 partículas vivas e 150 partes. Não invente IDs de asset.
Não use loadstring nem apague objetos que você não criou.
Para lembrar uma preferência, inclua <memoria>texto curto</memoria>.]] .. mem
end

local function callAI(userText, image)
	local messages = {}
	for _, m in ipairs(state.history) do table.insert(messages, { role = m.role, content = m.content }) end
	table.insert(messages, { role = "user", content = userText })

	local gemini = state.apiKey:sub(1, 6) ~= "sk-ant"
	local url, headers, body
	if gemini then
		local contents = {}
		for i, m in ipairs(messages) do
			local parts = { { text = m.content } }
			if image and i == #messages then
				table.insert(parts, { inlineData = { mimeType = image.mime, data = image.data } })
			end
			table.insert(contents, { role = m.role == "assistant" and "model" or "user", parts = parts })
		end
		url = GEMINI_URL .. GEMINI_MODEL .. ":generateContent"
		headers = { ["Content-Type"] = "application/json", ["x-goog-api-key"] = state.apiKey }
		body = { systemInstruction = { parts = { { text = systemPrompt() } } }, contents = contents,
			generationConfig = { maxOutputTokens = 16000 } }
	else
		if image then
			messages[#messages].content = {
				{ type = "image", source = { type = "base64", media_type = image.mime, data = image.data } },
				{ type = "text", text = userText },
			}
		end
		url = API_URL
		headers = { ["Content-Type"] = "application/json", ["x-api-key"] = state.apiKey,
			["anthropic-version"] = "2023-06-01" }
		body = { model = MODEL, max_tokens = 16000, system = systemPrompt(), messages = messages }
	end

	local ok, res = pcall(req, { Url = url, Method = "POST", Headers = headers, Body = HttpService:JSONEncode(body) })
	if not ok then return nil, tostring(res) end
	local okd, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if not okd then return nil, "Erro HTTP " .. tostring(res.StatusCode) end

	local parts = data.content
	if gemini then
		local c = data.candidates and data.candidates[1]
		parts = c and c.content and c.content.parts
	end
	if not parts then
		return nil, (data.error and data.error.message) or ("Erro HTTP " .. tostring(res.StatusCode))
	end
	local out = ""
	for _, p in ipairs(parts) do
		if p.text then out ..= p.text end
	end
	if out == "" then return nil, "A IA não respondeu. Tente de novo." end

	table.insert(state.history, { role = "user", content = userText .. (image and " [foto]" or "") })
	table.insert(state.history, { role = "assistant", content = out })
	while #state.history > MAX_HISTORY do table.remove(state.history, 1) end
	save()
	return out
end

local lastError
local logConn = LogService.MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageError then lastError = msg end
end)
gui.Destroying:Connect(function() logConn:Disconnect() end)

local function visible(reply)
	return (reply:gsub("```lua.*```", "[código]"):gsub("```lua.*", "[código cortado]")
		:gsub("<memoria>.-</memoria>", ""))
end

local busy = false
local function ask(text, image)
	busy = true
	send.Text = "..."
	for attempt = 0, MAX_FIXES do
		local thinking = addMessage("Pensando...", C.ai)
		local reply, err = callAI(text, image)
		thinking.Parent:Destroy()
		if not reply then addMessage("Erro: " .. tostring(err), C.err) break end

		for m in reply:gmatch("<memoria>(.-)</memoria>") do table.insert(state.memory, m) end
		save()
		addMessage(visible(reply), C.ai)

		local code = reply:match("```luau?%s*\n(.-)```")
		local problem
		if code then
			local fn, cerr = loadstring("local IA3D = (getgenv and getgenv() or _G).IA3D; " .. code)
			if not fn then
				problem = tostring(cerr)
			else
				local before = snapshot()
				local ok, rerr = pcall(fn)
				track(before)
				if not ok then problem = tostring(rerr) end
			end
		elseif reply:find("```lua") then
			problem = "o código veio cortado, faça uma versão menor"
		end

		if not problem then
			if code then lastError = nil addMessage("Pronto.", C.blue) end
			break
		end
		lastError = problem
		addMessage("Erro: " .. problem .. (attempt < MAX_FIXES and "\nCorrigindo sozinho..." or "\nToque em Corrigir para tentar de novo."), C.err)
		text = "Seu último código falhou: " .. problem .. "\nCorrija e mande o código COMPLETO."
		image = nil
	end
	send.Text = "Enviar"
	busy = false
end

local function hasKey()
	if state.apiKey == "" then addMessage("Cole sua chave API e clique em Salvar.", C.err) return false end
	return true
end

send.MouseButton1Click:Connect(function()
	local text = input.Text
	if busy or (text:match("^%s*$") and not photo) then return end
	if text == "/limpar" then input.Text = "" state.history = {} save() addMessage("Conversa apagada.", C.panel) return end
	if text == "/esquecer" then input.Text = "" state.memory = {} save() addMessage("Memória apagada.", C.panel) return end
	if text == "/memoria" then
		input.Text = ""
		addMessage(#state.memory > 0 and table.concat(state.memory, "\n") or "Ainda não guardei nada.", C.panel)
		return
	end
	local cmd = text:lower():gsub("^%s+", ""):gsub("[%s%.!]+$", "")
	local wipe = { ["/tirar"] = true, ["tira tudo"] = true, ["tire tudo"] = true, ["apaga tudo"] = true,
		["apague tudo"] = true, ["remove tudo"] = true, ["remova tudo"] = true }
	if wipe[cmd] then
		input.Text = ""
		addMessage("Removido: " .. removeAll() .. " item(ns) criado(s).", C.panel)
		return
	end
	if text == "/furacao" then
		input.Text = ""
		local before = snapshot()
		local made = tornado()
		track(before)
		addMessage(made and "Furacão criado na sua frente. /furacao de novo remove." or "Furacão removido.", C.panel)
		return
	end
	if not hasKey() then return end
	if text:match("^%s*$") then text = "Veja a foto e corrija o problema que aparece." end
	input.Text = ""
	local image = photo
	photo = nil
	photoBtn.BackgroundColor3 = C.panel
	addMessage(text, C.blue, true)
	ask(text, image)
end)

fixBtn.MouseButton1Click:Connect(function()
	if busy or not hasKey() then return end
	if not lastError then addMessage("Nenhum erro registrado.", C.panel) return end
	ask("Corrija este erro e mande o código COMPLETO: " .. lastError)
end)

keyBtn.MouseButton1Click:Connect(function()
	local k = keyBox.Text:gsub("%s", "")
	if k ~= "" and not k:find("•") then
		state.apiKey = k
		save()
		keyBox.Text = "••••••••••"
		addMessage("Chave salva.", C.blue)
	end
end)

for _, m in ipairs(state.history) do
	local mine = m.role == "user"
	addMessage(visible(m.content), mine and C.blue or C.ai, mine)
end
if #state.history == 0 then
	addMessage("Oi! Cole sua chave API em cima e me peça qualquer coisa.", C.ai)
end

main.Size = UDim2.fromOffset(340, 0)
TweenService:Create(main, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(340, H) }):Play()
