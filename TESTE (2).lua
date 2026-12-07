-- TESTE | menu roxo e preto + aba Farm (Farm Lixeiro)
-- Funciona como LocalScript ou via loadstring(game:HttpGet("LINK_RAW"))()
-- Créditos: kikobots | Discord: https://discord.gg/hC9sUpvfB

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local meuJogador = Players.LocalPlayer
local playerGui = meuJogador:WaitForChild("PlayerGui")

local DISCORD = "https://discord.gg/hC9sUpvfB"

---------------------------------------------------------------
-- CONFIGURAÇÃO DO FARM (ajuste conforme o mapa do Sintonia RP)
-- O script procura ProximityPrompts cujo texto/nome contenha
-- alguma dessas palavras (minúsculas).
---------------------------------------------------------------
local LIXO_PALAVRAS  = { "saco de lixo", "coletar", "pegar", "lixo", "trash", "garbage bag" }
local VENDA_PALAVRAS = { "entregar", "lixeira", "caçamba", "cacamba", "deliver", "dumpster", "vender", "venda", "sell" }
-- Aba Criminal
local CARRO_PALAVRAS = { "roubar carro", "roubar veículo", "roubar veiculo", "arrombar", "ligação direta", "ligacao direta", "furtar" }
local LOJA_PALAVRAS  = { "roubar mercadinho", "roubar loja", "roubar" }
local PEGAR_ATE      = 10    -- quantos lixos pegar antes de ir vender
-- Local onde ficam os lixeiros (teleporta UMA vez ao ligar).
-- Se souber a coordenada, coloque: POS_INICIO = Vector3.new(x, y, z)
local POS_INICIO     = nil
local INICIO_PALAVRAS = { "lixeiro", "garbage", "sanitation", "coleta" }
local ESPERA         = 0.4   -- tempo entre ações (segundos)

-- Se o script for executado de novo, fecha a versão antiga
local env = (getgenv and getgenv()) or _G
if env.TESTE_DESCARREGAR then pcall(env.TESTE_DESCARREGAR) end

local ativo = true
local farmLixeiro = false
local conexoes = {}
local function conectar(sinal, fn)
	local c = sinal:Connect(fn)
	table.insert(conexoes, c)
	return c
end
local descarregar

---------------------------------------------------------------
-- CORES
---------------------------------------------------------------
local ACENTO = Color3.fromRGB(150, 70, 255)
local PRETO = Color3.fromRGB(6, 4, 10)
local ROXO_FUNDO = Color3.fromRGB(78, 24, 150)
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
			if moveu then
				alvo.Position = UDim2.new(
					posInicial.X.Scale, posInicial.X.Offset + d.X,
					posInicial.Y.Scale, posInicial.Y.Offset + d.Y
				)
			end
		end
	end)
end

---------------------------------------------------------------
-- TELA (menu)
---------------------------------------------------------------
local alvoGui = (gethui and gethui()) or playerGui

local gui = Instance.new("ScreenGui")
gui.Name = "TESTE"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = alvoGui

---------------------------------------------------------------
-- JANELA
---------------------------------------------------------------
local W, H = 560, 340
local SB = 150  -- largura da barra lateral
local TOP = 38  -- altura da barra do topo

local raiz = Instance.new("Frame")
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
local tituloTxt = texto(painel, "TESTE", 14, TEXTO, true)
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

linhaH(0, TOP, SB)
linhaH(0, H - 62, SB)
linhaH(SB, TOP, W - SB)

---------------------------------------------------------------
-- BARRA DO TOPO (arrastável) + ÁREA DE CONTEÚDO
---------------------------------------------------------------
local topbar = Instance.new("Frame")
topbar.Position = UDim2.fromOffset(SB + 1, 0)
topbar.Size = UDim2.fromOffset(W - SB - 1, TOP)
topbar.BackgroundTransparency = 1
topbar.Parent = painel
arrastar(topbar, raiz)

local tituloAba = texto(topbar, "Farme", 13, TEXTO, true)
tituloAba.Position = UDim2.fromOffset(16, 0)
tituloAba.Size = UDim2.new(1, -32, 1, 0)

local areaConteudo = Instance.new("Frame")
areaConteudo.Position = UDim2.fromOffset(SB + 1, TOP + 1)
areaConteudo.Size = UDim2.fromOffset(W - SB - 1, H - TOP - 1)
areaConteudo.BackgroundTransparency = 1
areaConteudo.Parent = painel

---------------------------------------------------------------
-- ABA "FARM" NA BARRA LATERAL
---------------------------------------------------------------
local abaFarm = Instance.new("TextButton")
abaFarm.Position = UDim2.fromOffset(10, TOP + 10)
abaFarm.Size = UDim2.fromOffset(SB - 20, 30)
abaFarm.BackgroundColor3 = ACENTO
abaFarm.BackgroundTransparency = 0.6
abaFarm.BorderSizePixel = 0
abaFarm.AutoButtonColor = false
abaFarm.Text = "  Farme"
abaFarm.TextSize = 12
abaFarm.Font = Enum.Font.GothamBold
abaFarm.TextColor3 = TEXTO
abaFarm.TextXAlignment = Enum.TextXAlignment.Left
abaFarm.Parent = painel
arredondar(abaFarm, 8)
borda(abaFarm, ACENTO, 0.4, 1)

---------------------------------------------------------------
-- PÁGINA FARM: botão "Farm Lixeiro"
---------------------------------------------------------------
local paginaFarm = Instance.new("Frame")
paginaFarm.Size = UDim2.fromScale(1, 1)
paginaFarm.BackgroundTransparency = 1
paginaFarm.Parent = areaConteudo

local cartao = Instance.new("Frame")
cartao.Position = UDim2.fromOffset(14, 14)
cartao.Size = UDim2.new(1, -28, 0, 56)
cartao.BackgroundColor3 = TRILHO_OFF
cartao.BackgroundTransparency = 0.35
cartao.BorderSizePixel = 0
cartao.Parent = paginaFarm
arredondar(cartao, 10)
borda(cartao, BORDA, 0.6)

local cartaoNome = texto(cartao, "Auto Farme Lixeiro", 13, TEXTO, true)
cartaoNome.Position = UDim2.fromOffset(14, 8)
cartaoNome.Size = UDim2.new(1, -80, 0, 18)

local cartaoStatus = texto(cartao, "Desligado", 10, MUTE, false)
cartaoStatus.Position = UDim2.fromOffset(14, 28)
cartaoStatus.Size = UDim2.new(1, -80, 0, 16)

local trilho = Instance.new("TextButton")
trilho.AnchorPoint = Vector2.new(1, 0.5)
trilho.Position = UDim2.new(1, -14, 0.5, 0)
trilho.Size = UDim2.fromOffset(42, 22)
trilho.BackgroundColor3 = TRILHO_OFF
trilho.BorderSizePixel = 0
trilho.AutoButtonColor = false
trilho.Text = ""
trilho.Parent = cartao
arredondar(trilho, 11)

local bolinha = Instance.new("Frame")
bolinha.Position = UDim2.fromOffset(3, 3)
bolinha.Size = UDim2.fromOffset(16, 16)
bolinha.BackgroundColor3 = TEXTO
bolinha.BorderSizePixel = 0
bolinha.Parent = trilho
arredondar(bolinha, 8)

local function status(txt)
	cartaoStatus.Text = txt
end

local function atualizarSwitch()
	TweenService:Create(trilho, TweenInfo.new(0.2), {
		BackgroundColor3 = farmLixeiro and ACENTO or TRILHO_OFF,
	}):Play()
	TweenService:Create(bolinha, TweenInfo.new(0.2), {
		Position = farmLixeiro and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
	}):Play()
end

---------------------------------------------------------------
-- LÓGICA DO FARM LIXEIRO
---------------------------------------------------------------
local function contemPalavra(str, lista)
	str = string.lower(str)
	for _, p in ipairs(lista) do
		if string.find(str, p, 1, true) then return true end
	end
	return false
end

local function textoDoPrompt(prompt)
	local partes = { prompt.Name }
	if prompt:IsA("ProximityPrompt") then
		table.insert(partes, prompt.ObjectText)
		table.insert(partes, prompt.ActionText)
	end
	local pai = prompt.Parent
	for _ = 1, 3 do
		if not pai or pai == workspace then break end
		table.insert(partes, pai.Name)
		pai = pai.Parent
	end
	return table.concat(partes, " ")
end

local function posicaoDo(prompt)
	local p = prompt.Parent
	if p and p:IsA("BasePart") then return p.Position end
	if p and p:IsA("Attachment") then return p.WorldPosition end
	if p and p:IsA("Model") then return p:GetPivot().Position end
	local part = p and p:FindFirstAncestorWhichIsA("BasePart")
	return part and part.Position or nil
end

local function raizDoPersonagem()
	local char = meuJogador.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function irAte(pos)
	local hrp = raizDoPersonagem()
	if not hrp or not pos then return false end
	hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	return true
end

-- Anda até a posição (sem teleportar). Pula se ficar preso.
local function andarAte(pos, continuar)
	local char = meuJogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = raizDoPersonagem()
	if not hum or not hrp or not pos then return false end
	local inicio = os.clock()
	local ultimoPos, ultimoT = hrp.Position, os.clock()
	while ativo and (continuar and continuar() or (not continuar and farmLixeiro)) do
		local a = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
		local b = Vector3.new(pos.X, 0, pos.Z)
		if (a - b).Magnitude <= 4 then return true end
		if os.clock() - inicio > 30 then return false end
		if os.clock() - ultimoT > 1.2 then
			if (hrp.Position - ultimoPos).Magnitude < 1 then hum.Jump = true end
			ultimoPos, ultimoT = hrp.Position, os.clock()
		end
		hum:MoveTo(pos)
		task.wait(0.15)
	end
	return false
end

-- Teleporta uma única vez para o local dos lixeiros
local function teleportarInicio()
	if POS_INICIO then return irAte(POS_INICIO) end
	for _, d in ipairs(workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("ProximityPrompt")) and contemPalavra(textoDoPrompt(d), INICIO_PALAVRAS) then
			local pos = d:IsA("ProximityPrompt") and posicaoDo(d) or d.Position
			if pos and irAte(pos) then return true end
		end
	end
	return false
end

local function acionar(prompt)
	if fireproximityprompt then
		pcall(fireproximityprompt, prompt)
	else
		pcall(function()
			prompt:InputHoldBegin()
			task.wait((prompt.HoldDuration or 0) + 0.1)
			prompt:InputHoldEnd()
		end)
	end
end

-- Devolve os prompts ativos que combinam com a lista (e não com a de exclusão)
local ignorados = {} -- [prompt] = os.clock() até quando ignorar
local function ignorar(p, seg) ignorados[p] = os.clock() + (seg or 1e9) end
local function textoProprio(d)
	if (d.ObjectText or "") == "" and (d.ActionText or "") == "" then return textoDoPrompt(d) end
	return d.Name .. " " .. d.ObjectText .. " " .. d.ActionText
end
local function buscarPrompts(lista, excluir)
	local achados = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Enabled and (ignorados[d] or 0) < os.clock() then
			local t = textoProprio(d)
			if contemPalavra(t, lista) and not (excluir and contemPalavra(t, excluir)) then
				table.insert(achados, d)
			end
		end
	end
	return achados
end

local function maisPerto(prompts)
	local hrp = raizDoPersonagem()
	if not hrp then return nil end
	local melhor, dist = nil, math.huge
	for _, p in ipairs(prompts) do
		local pos = posicaoDo(p)
		if pos then
			local d = (pos - hrp.Position).Magnitude
			if d < dist then melhor, dist = p, d end
		end
	end
	return melhor
end

task.spawn(function()
	local coletados = 0
	local iniciou = false
	while ativo do
		if not farmLixeiro then
			coletados = 0
			iniciou = false
			ignorados = {}
			task.wait(0.3)
		else
			local ok = pcall(function()
				if not iniciou then
					status("Indo para o local dos lixeiros...")
					if not teleportarInicio() then status("Local não achado, começando daqui") end
					iniciou = true
					task.wait(1)
				end
				if coletados < PEGAR_ATE then
					local lixos = buscarPrompts(LIXO_PALAVRAS, VENDA_PALAVRAS)
					local alvo = maisPerto(lixos)
					if alvo then
						status("Pegando lixo (" .. (coletados + 1) .. "/" .. PEGAR_ATE .. ")")
						if andarAte(posicaoDo(alvo)) then
							task.wait(ESPERA)
							acionar(alvo)
							coletados += 1
						elseif farmLixeiro then
							ignorar(alvo) -- não alcançou, tenta outro
						end
					else
						if coletados > 0 then
							coletados = PEGAR_ATE -- sem mais lixo, vai vender
						else
							status("Nenhum lixo encontrado")
							task.wait(1.5)
						end
					end
				else
					local vendas = buscarPrompts(VENDA_PALAVRAS)
					local alvo = maisPerto(vendas)
					if alvo then
						status("Vendendo...")
						if andarAte(posicaoDo(alvo)) then
							task.wait(ESPERA)
							acionar(alvo)
							coletados = 0
							ignorados = {}
						else
							task.wait(1)
						end
					else
						status("Ponto de venda não encontrado")
						task.wait(1.5)
					end
				end
				task.wait(ESPERA)
			end)
			if not ok then task.wait(1) end
		end
	end
end)

local function alternarFarm()
	farmLixeiro = not farmLixeiro
	atualizarSwitch()
	status(farmLixeiro and "Ligado - procurando lixo..." or "Desligado")
end
trilho.MouseButton1Click:Connect(alternarFarm)


---------------------------------------------------------------
-- ABA "CRIMINAL"
---------------------------------------------------------------
local roubarCarro, roubarLoja = false, false

local abaCrim = Instance.new("TextButton")
abaCrim.Position = UDim2.fromOffset(10, TOP + 46)
abaCrim.Size = UDim2.fromOffset(SB - 20, 30)
abaCrim.BackgroundColor3 = ACENTO
abaCrim.BackgroundTransparency = 0.9
abaCrim.BorderSizePixel = 0
abaCrim.AutoButtonColor = false
abaCrim.Text = "  Criminal"
abaCrim.TextSize = 12
abaCrim.Font = Enum.Font.GothamBold
abaCrim.TextColor3 = TEXTO
abaCrim.TextXAlignment = Enum.TextXAlignment.Left
abaCrim.Parent = painel
arredondar(abaCrim, 8)

local paginaCrim = Instance.new("Frame")
paginaCrim.Size = UDim2.fromScale(1, 1)
paginaCrim.BackgroundTransparency = 1
paginaCrim.Visible = false
paginaCrim.Parent = areaConteudo

local function trocarAba(nome)
	paginaFarm.Visible = (nome == "Farme")
	paginaCrim.Visible = (nome == "Criminal")
	tituloAba.Text = nome
	abaFarm.BackgroundTransparency = (nome == "Farme") and 0.6 or 0.9
	abaCrim.BackgroundTransparency = (nome == "Criminal") and 0.6 or 0.9
end
abaFarm.MouseButton1Click:Connect(function() trocarAba("Farme") end)
abaCrim.MouseButton1Click:Connect(function() trocarAba("Criminal") end)

-- Cria um cartão com botão liga/desliga. Devolve função de status.
local function criarSwitch(pagina, y, nome, aoMudar)
	local c = Instance.new("Frame")
	c.Position = UDim2.fromOffset(14, y)
	c.Size = UDim2.new(1, -28, 0, 56)
	c.BackgroundColor3 = TRILHO_OFF
	c.BackgroundTransparency = 0.35
	c.BorderSizePixel = 0
	c.Parent = pagina
	arredondar(c, 10)
	borda(c, BORDA, 0.6)

	local n = texto(c, nome, 13, TEXTO, true)
	n.Position = UDim2.fromOffset(14, 8)
	n.Size = UDim2.new(1, -80, 0, 18)
	local st = texto(c, "Desligado", 10, MUTE, false)
	st.Position = UDim2.fromOffset(14, 28)
	st.Size = UDim2.new(1, -80, 0, 16)
	st.TextTruncate = Enum.TextTruncate.AtEnd

	local tr = Instance.new("TextButton")
	tr.AnchorPoint = Vector2.new(1, 0.5)
	tr.Position = UDim2.new(1, -14, 0.5, 0)
	tr.Size = UDim2.fromOffset(42, 22)
	tr.BackgroundColor3 = TRILHO_OFF
	tr.BorderSizePixel = 0
	tr.AutoButtonColor = false
	tr.Text = ""
	tr.Parent = c
	arredondar(tr, 11)
	local bo = Instance.new("Frame")
	bo.Position = UDim2.fromOffset(3, 3)
	bo.Size = UDim2.fromOffset(16, 16)
	bo.BackgroundColor3 = TEXTO
	bo.BorderSizePixel = 0
	bo.Parent = tr
	arredondar(bo, 8)

	local ligado = false
	tr.MouseButton1Click:Connect(function()
		ligado = not ligado
		TweenService:Create(tr, TweenInfo.new(0.2), { BackgroundColor3 = ligado and ACENTO or TRILHO_OFF }):Play()
		TweenService:Create(bo, TweenInfo.new(0.2), { Position = ligado and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }):Play()
		st.Text = ligado and "Ligado - procurando..." or "Desligado"
		aoMudar(ligado)
	end)
	return function(txt) st.Text = txt end
end

local statusCarro = criarSwitch(paginaCrim, 14, "Auto Roubar Carro", function(v) roubarCarro = v end)
local statusLoja  = criarSwitch(paginaCrim, 80, "Auto Roubar Loja", function(v) roubarLoja = v end)

-- ===== Minigame: traço vermelho gira; quando está no verde, aperta T (5 vezes) =====
local QTE_TOLERANCIA = 10   -- graus de margem para apertar T (ajuste se errar)
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function apertarT()
	if VIM then
		pcall(function()
			VIM:SendKeyEvent(true, Enum.KeyCode.T, false, game)
			task.wait(0.03)
			VIM:SendKeyEvent(false, Enum.KeyCode.T, false, game)
		end)
	elseif keypress and keyrelease then
		pcall(function() keypress(0x54) task.wait(0.03) keyrelease(0x54) end)
	end
end

local function achaLabelErros()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Visible and string.find(string.lower(d.Text), "erros", 1, true) then
			return d
		end
	end
	return nil
end

local function coresDe(o)
	local cs = {}
	if o:IsA("GuiObject") then
		if o.BackgroundTransparency < 0.95 then table.insert(cs, o.BackgroundColor3) end
		if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.ImageTransparency < 0.95 then
			table.insert(cs, o.ImageColor3)
		end
	end
	for _, f in ipairs(o:GetChildren()) do
		if f:IsA("UIStroke") then table.insert(cs, f.Color) end
	end
	return cs
end
local function ehVermelho(c) return c.R > 0.6 and c.G < 0.35 and c.B < 0.35 end
local function ehVerde(c) return c.G > 0.55 and c.R < 0.5 and c.B < 0.6 and c.G - c.R > 0.25 end

local function centroDe(o) return o.AbsolutePosition + o.AbsoluteSize / 2 end
local function diffAngulo(a, b)
	local d = (a - b) % 360
	if d > 180 then d = d - 360 end
	return math.abs(d)
end
-- ângulo do objeto: 0 = topo, sentido horário. Se o objeto está longe do centro
-- do anel usa a posição; senão usa a rotação dele.
local function anguloDe(o, centro, raio)
	local c = centroDe(o)
	local v = c - centro
	if v.Magnitude > raio * 0.25 then
		return math.deg(math.atan2(v.X, -v.Y)) % 360
	end
	return o.AbsoluteRotation % 360
end

-- Devolve false se não achou o traço vermelho / zona verde (aí fica manual)
local function autoMinigame(label, setStatus, ligado)
	local raiz = label:FindFirstAncestorOfClass("ScreenGui") or playerGui
	local vermelho, verde, anel
	local melhorArea = 0
	for _, o in ipairs(raiz:GetDescendants()) do
		if o:IsA("GuiObject") and o.Visible then
			if o.AbsoluteSize.X > melhorArea and math.abs(o.AbsoluteSize.X - o.AbsoluteSize.Y) < 6
				and o.AbsoluteSize.X < 600 then
				melhorArea = o.AbsoluteSize.X
				anel = o
			end
			for _, c in ipairs(coresDe(o)) do
				if not vermelho and ehVermelho(c) then vermelho = o end
				if not verde and ehVerde(c) then verde = o end
			end
		end
	end
	if not (vermelho and verde and anel) then return false end

	setStatus("Minigame: automático (T)")
	local centro = centroDe(anel)
	local raio = anel.AbsoluteSize.X / 2
	local t0, ultimoT = os.clock(), 0
	while ativo and ligado() and os.clock() - t0 < 100 do
		if not label.Parent or not label.Visible then break end
		centro = centroDe(anel)
		local av = anguloDe(vermelho, centro, raio)
		local ag = anguloDe(verde, centro, raio)
		if diffAngulo(av, ag) <= QTE_TOLERANCIA and os.clock() - ultimoT > 0.7 then
			apertarT()
			ultimoT = os.clock()
		end
		task.wait()
	end
	return true
end

-- Espera o minigame aparecer e acabar
local function esperarMinigame(setStatus, ligado)
	local t0 = os.clock()
	local label
	while ativo and ligado() and os.clock() - t0 < 4 do
		label = achaLabelErros()
		if label then break end
		task.wait(0.3)
	end
	if not label then return end
	local feito = false
	local ok, r = pcall(autoMinigame, label, setStatus, ligado)
	feito = ok and r
	if not feito then setStatus("Minigame (T): faça manual") end
	local t1 = os.clock()
	while ativo and ligado() and os.clock() - t1 < 100 do
		if not achaLabelErros() then break end
		task.wait(0.5)
	end
end

local function loopCrime(nome, palavras, excluir, ligado, setStatus, recarga)
	task.spawn(function()
		while ativo do
			if not ligado() then
				task.wait(0.4)
			else
				local ok = pcall(function()
					local alvo = maisPerto(buscarPrompts(palavras, excluir))
					if not alvo then
						setStatus("Nenhum alvo disponível")
						task.wait(2)
						return
					end
					setStatus("Indo até o alvo...")
					if andarAte(posicaoDo(alvo), ligado) then
						task.wait(ESPERA)
						setStatus(nome .. "...")
						acionar(alvo)
						esperarMinigame(setStatus, ligado)
						ignorar(alvo, recarga)
						setStatus("Feito, procurando próximo...")
					elseif ligado() then
						ignorar(alvo, 30)
					end
				end)
				if not ok then task.wait(1) end
				task.wait(ESPERA)
			end
		end
	end)
end
loopCrime("Roubando carro", CARRO_PALAVRAS, nil, function() return roubarCarro end, statusCarro, 120)
loopCrime("Roubando loja", LOJA_PALAVRAS, CARRO_PALAVRAS, function() return roubarLoja end, statusLoja, 300)

-- Scanner: copia para a área de transferência o que o script enxerga
local btnScan = Instance.new("TextButton")
btnScan.Position = UDim2.fromOffset(14, 146)
btnScan.Size = UDim2.new(1, -28, 0, 34)
btnScan.BackgroundColor3 = ACENTO
btnScan.BackgroundTransparency = 0.6
btnScan.BorderSizePixel = 0
btnScan.AutoButtonColor = false
btnScan.Text = "Escanear (copiar dados do jogo)"
btnScan.TextSize = 12
btnScan.Font = Enum.Font.GothamBold
btnScan.TextColor3 = TEXTO
btnScan.Parent = paginaCrim
arredondar(btnScan, 8)

btnScan.MouseButton1Click:Connect(function()
	local out = {}
	local hrp = raizDoPersonagem()
	if hrp then table.insert(out, "MINHA POS: " .. tostring(hrp.Position)) end
	table.insert(out, "--- PROMPTS ---")
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			local p = posicaoDo(d)
			table.insert(out, string.format("%s | obj='%s' act='%s' hold=%s en=%s | %s | %s",
				d.Name, d.ObjectText, d.ActionText, tostring(d.HoldDuration), tostring(d.Enabled),
				p and tostring(p) or "?", d:GetFullName()))
		end
	end
	table.insert(out, "--- GUI (minigame/erros/tempo) ---")
	local function ct(c) return string.format("(%d,%d,%d)", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255)) end
	local feitos = {}
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then
			local t = string.lower(d.Text)
			if string.find(t, "erros", 1, true) or string.find(t, "tempo", 1, true) or string.find(t, "roubar", 1, true) then
				table.insert(out, "TEXT '" .. d.Text .. "' vis=" .. tostring(d.Visible) .. " | " .. d:GetFullName())
				local sg = d:FindFirstAncestorOfClass("ScreenGui")
				if sg and not feitos[sg] then
					feitos[sg] = true
					table.insert(out, "  GUI " .. sg.Name .. ":")
					for _, f in ipairs(sg:GetDescendants()) do
						if f:IsA("GuiObject") then
							local extra = ""
							if f.BackgroundTransparency < 1 then extra = extra .. " bg=" .. ct(f.BackgroundColor3) end
							if f:IsA("ImageLabel") then extra = extra .. " img=" .. ct(f.ImageColor3) .. " " .. f.Image end
							table.insert(out, string.format("   %s '%s' rot=%.1f abs=%.1f pos=%d,%d size=%d,%d vis=%s%s",
								f.ClassName, f.Name, f.Rotation, f.AbsoluteRotation,
								math.floor(f.AbsolutePosition.X), math.floor(f.AbsolutePosition.Y),
								math.floor(f.AbsoluteSize.X), math.floor(f.AbsoluteSize.Y), tostring(f.Visible), extra))
						elseif f:IsA("UIStroke") then
							table.insert(out, "     UIStroke " .. ct(f.Color) .. " em " .. f.Parent.Name)
						elseif f:IsA("UIGradient") then
							local ks = {}
							for _, k in ipairs(f.Color.Keypoints) do table.insert(ks, string.format("%.2f:%s", k.Time, ct(k.Value))) end
							table.insert(out, "     UIGradient rot=" .. f.Rotation .. " em " .. f.Parent.Name .. " [" .. table.concat(ks, " ") .. "]")
						end
					end
				end
			end
		end
	end
	table.insert(out, "--- REMOTES ---")
	for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
		if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
			table.insert(out, d.ClassName .. " " .. d:GetFullName())
		end
	end
	local txt = table.concat(out, "\n")
	print(txt)
	if setclipboard then
		setclipboard(txt)
		btnScan.Text = "Copiado! Cole no chat"
	else
		btnScan.Text = "Sem setclipboard: veja o console (F9)"
	end
	task.delay(3, function() btnScan.Text = "Escanear (copiar dados do jogo)" end)
end)

---------------------------------------------------------------
-- PERFIL NO RODAPÉ DA BARRA LATERAL
---------------------------------------------------------------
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

---------------------------------------------------------------
-- BOTÃO ABRIR/FECHAR (bolinha sem texto, arrastável)
---------------------------------------------------------------
local botao = Instance.new("Frame")
botao.Size = UDim2.fromOffset(46, 46)
botao.Position = UDim2.new(0, 16, 0.5, -23)
botao.BackgroundColor3 = Color3.new(1, 1, 1)
botao.BorderSizePixel = 0
botao.Parent = gui
arredondar(botao, 23)
degradePretoRoxo().Parent = botao

local bordaBotao = borda(botao, ACENTO, 0.15, 2)

arrastar(botao, botao, function()
	raiz.Visible = not raiz.Visible
	bordaBotao.Transparency = 0.6
	TweenService:Create(bordaBotao, TweenInfo.new(0.25), { Transparency = 0.15 }):Play()
end)

---------------------------------------------------------------
-- DESCARREGAR
---------------------------------------------------------------
descarregar = function()
	ativo = false
	farmLixeiro = false
	roubarCarro, roubarLoja = false, false
	for _, c in ipairs(conexoes) do pcall(function() c:Disconnect() end) end
	conexoes = {}
	pcall(function() gui:Destroy() end)
	if env.TESTE_DESCARREGAR == descarregar then env.TESTE_DESCARREGAR = nil end
end
env.TESTE_DESCARREGAR = descarregar
