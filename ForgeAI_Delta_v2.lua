-- FORGE AI 2.0 - Delta Executor / construtor local
-- IMPORTANTE:
-- * Cria e modifica objetos SOMENTE no cliente (Workspace local).
-- * Nao ganha acesso ao editor interno do Studio Lite e nao salva/publica o jogo.
-- * Para edicao permanente, use um plugin/script executado dentro do Studio.
-- * A IA nunca executa codigo Lua remoto. Ela envia uma lista segura de acoes
--   (Parts, Models, pastas e interfaces) que voce revisa e aplica.
--
-- API: endpoint compativel com OpenAI Chat Completions.
-- Configure a chave na interface. Nao compartilhe sua chave.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
    Endpoint = "https://api.openai.com/v1/chat/completions",
    Model = "gpt-4o-mini",
    ApiKey = "",
}
local MAX_ACTIONS = 80
local MAX_SIZE = 500
local MAX_COORD = 2000
local MAX_TEXT = 1800

local oldGui = playerGui:FindFirstChild("ForgeAI")
if oldGui then oldGui:Destroy() end
local oldWorld = workspace:FindFirstChild("ForgeAI_Created")
if oldWorld then oldWorld:Destroy() end

local created = Instance.new("Folder")
created.Name = "ForgeAI_Created"
created.Parent = workspace

local function getRequest()
    if type(request) == "function" then return request end
    if type(http_request) == "function" then return http_request end
    if syn and type(syn.request) == "function" then return syn.request end
    return nil
end

local function clampNumber(v, lo, hi, fallback)
    v = tonumber(v)
    if not v or v ~= v then return fallback end
    return math.clamp(v, lo, hi)
end

local function safeName(v, fallback)
    if type(v) ~= "string" then return fallback end
    v = v:gsub("[%c]", ""):sub(1, 48)
    if v == "" then return fallback end
    return v
end

local palette = {
    stone=Color3.fromRGB(125,130,138), darkstone=Color3.fromRGB(65,70,78),
    grass=Color3.fromRGB(75,125,68), wood=Color3.fromRGB(115,75,45),
    roof=Color3.fromRGB(90,45,42), sand=Color3.fromRGB(194,170,116),
    water=Color3.fromRGB(50,125,180), gold=Color3.fromRGB(218,174,70),
    red=Color3.fromRGB(170,55,50), blue=Color3.fromRGB(55,100,180),
    white=Color3.fromRGB(235,235,230), black=Color3.fromRGB(25,27,31),
    green=Color3.fromRGB(50,145,80), purple=Color3.fromRGB(115,75,160),
}
local materials = {
    smooth=Enum.Material.SmoothPlastic, stone=Enum.Material.Slate,
    grass=Enum.Material.Grass, wood=Enum.Material.WoodPlanks,
    metal=Enum.Material.Metal, glass=Enum.Material.Glass,
    concrete=Enum.Material.Concrete, sand=Enum.Material.Sand,
    neon=Enum.Material.Neon, brick=Enum.Material.Brick,
    cobble=Enum.Material.Cobblestone,
}

-- Acoes permitidas: folder, part, model, label, button, delete.
-- Nenhuma acao aceita codigo Lua executavel.
local function makePart(action, parent)
    local size = action.size or {}
    local pos = action.position or {}
    local sx = clampNumber(size.x,1,MAX_SIZE,12)
    local sy = clampNumber(size.y,1,MAX_SIZE,4)
    local sz = clampNumber(size.z,1,MAX_SIZE,12)
    local x = clampNumber(pos.x,-MAX_COORD,MAX_COORD,0)
    local y = clampNumber(pos.y,-MAX_COORD,MAX_COORD,5)
    local z = clampNumber(pos.z,-MAX_COORD,MAX_COORD,0)
    local color = palette[string.lower(tostring(action.color or "stone"))] or palette.stone
    local material = materials[string.lower(tostring(action.material or "smooth"))] or materials.smooth
    local p = Instance.new("Part")
    p.Name = safeName(action.name,"ForgePart")
    p.Size = Vector3.new(sx,sy,sz)
    p.Position = Vector3.new(x,y,z)
    p.Anchored = action.anchored ~= false
    p.CanCollide = action.collide ~= false
    p.Color = color
    p.Material = material
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function applyActions(actions)
    if type(actions) ~= "table" then return false,"Lista de acoes invalida." end
    if #actions > MAX_ACTIONS then return false,"Limite de "..MAX_ACTIONS.." acoes por aplicacao." end
    local made = {}
    local nameMap = {}
    for _, item in ipairs(actions) do
        if type(item) ~= "table" or type(item.type) ~= "string" then
            return false,"Acao ignorada: formato invalido."
        end
        local typ = string.lower(item.type)
        if typ == "folder" then
            local f = Instance.new("Folder")
            f.Name = safeName(item.name,"ForgeFolder")
            f.Parent = created
            nameMap[f.Name] = f
            table.insert(made,f)
        elseif typ == "model" then
            local m = Instance.new("Model")
            m.Name = safeName(item.name,"ForgeModel")
            m.Parent = created
            nameMap[m.Name] = m
            table.insert(made,m)
        elseif typ == "part" then
            local parent = created
            if type(item.parent) == "string" and nameMap[item.parent] then
                parent = nameMap[item.parent]
            end
            local p = makePart(item,parent)
            nameMap[p.Name] = p
            table.insert(made,p)
        elseif typ == "delete" then
            local target = safeName(item.name,"")
            local obj = created:FindFirstChild(target,true)
            if obj then obj:Destroy() end
        elseif typ == "label" or typ == "button" then
            local gui = Instance.new("BillboardGui")
            gui.Name = safeName(item.name,"ForgeBillboard")
            gui.Size = UDim2.fromOffset(220,typ=="label" and 55 or 65)
            gui.StudsOffset = Vector3.new(0,5,0)
            gui.AlwaysOnTop = true
            local pos = item.position or {}
            local anchor = makePart({
                name=gui.Name.."_Anchor",size={x=1,y=1,z=1},
                position=pos,color="black",material="smooth"
            },created)
            anchor.Transparency=1; anchor.CanCollide=false
            gui.Adornee=anchor; gui.Parent=anchor
            local text = Instance.new(typ=="button" and "TextButton" or "TextLabel")
            text.Size=UDim2.fromScale(1,1)
            text.BackgroundColor3=Color3.fromRGB(18,22,31)
            text.BackgroundTransparency=.12
            text.TextColor3=Color3.fromRGB(245,245,250)
            text.Text= safeName(item.text,typ=="button" and "INTERACT" or "POI")
            text.TextScaled=true
            text.Font=Enum.Font.GothamBold
            text.Parent=gui
            local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,10); c.Parent=text
            table.insert(made,anchor)
        else
            return false,"Tipo de acao nao permitido: "..typ
        end
    end
    return true,"Aplicado: "..#made.." objetos criados. Tudo esta em Workspace > ForgeAI_Created."
end

-- Interface
local gui=Instance.new("ScreenGui")
gui.Name="ForgeAI"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.Parent=playerGui
local function ui(class,props,parent)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local function corner(o,r)
    ui("UICorner",{CornerRadius=UDim.new(0,r or 13)},o)
end
local function outline(o,c)
    ui("UIStroke",{Color=c or Color3.fromRGB(53,67,95),Thickness=1},o)
end
local bg=Color3.fromRGB(5,7,13)
local panel=ui("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.52),
    Size=UDim2.new(.92,0,.82,0),BackgroundColor3=bg,BorderSizePixel=0},gui)
corner(panel,22); outline(panel,Color3.fromRGB(66,82,116))
local top=ui("Frame",{Size=UDim2.new(1,0,0,52),BackgroundTransparency=1},panel)
ui("TextLabel",{Position=UDim2.new(0,14,0,0),Size=UDim2.new(.65,0,1,0),
    BackgroundTransparency=1,Text="◈ ForgeAI 2.0",TextColor3=Color3.fromRGB(240,243,250),
    Font=Enum.Font.GothamBold,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left},top)
local status=ui("TextLabel",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),
    Size=UDim2.new(0,110,0,28),BackgroundColor3=Color3.fromRGB(20,27,39),
    Text="● Sem API",TextColor3=Color3.fromRGB(160,170,190),
    Font=Enum.Font.GothamBold,TextSize=11},top); corner(status,14)
ui("Frame",{Position=UDim2.new(0,0,0,52),Size=UDim2.new(1,0,0,1),
    BackgroundColor3=Color3.fromRGB(40,48,65),BorderSizePixel=0},panel)

local chat=ui("ScrollingFrame",{Position=UDim2.new(0,10,0,60),Size=UDim2.new(1,-20,1,-190),
    BackgroundColor3=Color3.fromRGB(14,18,27),BorderSizePixel=0,
    ScrollBarThickness=4,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new()},panel)
corner(chat,13)
ui("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,10),
    PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},chat)
ui("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},chat)

local function message(who,body,isAI)
    local f=ui("Frame",{Size=UDim2.new(1,-4,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=isAI and Color3.fromRGB(26,34,50) or Color3.fromRGB(32,44,68),
        BorderSizePixel=0},chat); corner(f,10)
    ui("UIPadding",{PaddingTop=UDim.new(0,9),PaddingBottom=UDim.new(0,9),
        PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},f)
    ui("UIListLayout",{Padding=UDim.new(0,5)},f)
    ui("TextLabel",{Size=UDim2.new(1,0,0,17),BackgroundTransparency=1,
        Text=who,TextColor3=Color3.fromRGB(120,165,255),Font=Enum.Font.GothamBold,
        TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},f)
    ui("TextLabel",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,Text=body,TextColor3=Color3.fromRGB(235,239,247),
        Font=Enum.Font.Code,TextSize=12,TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},f)
    task.defer(function() chat.CanvasPosition=Vector2.new(0,chat.AbsoluteCanvasSize.Y) end)
end
message("FORGE AI","Sou sua assistente de construcao Roblox. Posso planejar e gerar mapas, modelos feitos de Parts, placas e estruturas. Quando a resposta incluir acoes estruturadas, voce pode visualizar e aplicar no seu cliente. Isso nao edita nem salva o projeto no Studio Lite.",true)

local composer=ui("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,-8),
    Size=UDim2.new(1,0,0,118),BackgroundTransparency=1},panel)
local prompt=ui("TextBox",{Position=UDim2.new(0,0,0,0),Size=UDim2.new(1,0,0,48),
    BackgroundColor3=Color3.fromRGB(13,17,26),TextColor3=Color3.fromRGB(240,243,250),
    PlaceholderColor3=Color3.fromRGB(145,155,175),PlaceholderText="Ex.: crie um castelo medieval grande...",
    Text="",ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,
    Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},composer)
corner(prompt,11); outline(prompt)
ui("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),
    PaddingTop=UDim.new(0,6),PaddingBottom=UDim.new(0,6)},prompt)

local function smallButton(text,x,w,color)
    local b=ui("TextButton",{Position=UDim2.new(x,0,0,57),Size=UDim2.new(w,0,0,35),
        BackgroundColor3=color,Text=text,TextColor3=Color3.fromRGB(245,247,250),
        Font=Enum.Font.GothamBold,TextSize=11},composer)
    corner(b,10); return b
end
local settings=smallButton("⚙ API",0,.22,Color3.fromRGB(38,47,65))
local send=smallButton("➤ ENVIAR",.25,.28,Color3.fromRGB(43,88,220))
local preview=smallButton("PRÉVIA",.56,.19,Color3.fromRGB(73,78,96))
local apply=smallButton("APLICAR",.78,.22,Color3.fromRGB(35,125,82))

-- Janela de configuracao
local modal=ui("Frame",{Visible=false,ZIndex=5,AnchorPoint=Vector2.new(.5,.5),
    Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.88,0,.66,0),
    BackgroundColor3=Color3.fromRGB(12,16,25)},panel); corner(modal,16); outline(modal)
ui("TextLabel",{ZIndex=6,Position=UDim2.new(0,12,0,6),Size=UDim2.new(1,-24,0,28),
    BackgroundTransparency=1,Text="CONFIGURAR PROVEDOR DE IA",TextColor3=Color3.new(1,1,1),
    Font=Enum.Font.GothamBold,TextSize=13},modal)
local function configField(label,value,y)
    ui("TextLabel",{ZIndex=6,Position=UDim2.new(0,12,0,y),Size=UDim2.new(1,-24,0,16),
        BackgroundTransparency=1,Text=label,TextColor3=Color3.fromRGB(155,165,185),
        Font=Enum.Font.Gotham,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left},modal)
    local t=ui("TextBox",{ZIndex=6,Position=UDim2.new(0,12,0,y+17),Size=UDim2.new(1,-24,0,32),
        BackgroundColor3=Color3.fromRGB(24,30,43),TextColor3=Color3.new(1,1,1),
        PlaceholderText=label,Text=value,ClearTextOnFocus=false,
        Font=Enum.Font.Code,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left},modal)
    corner(t,7); return t
end
local endpoint=configField("ENDPOINT OPENAI-COMPATIBLE",CONFIG.Endpoint,40)
local model=configField("MODELO",CONFIG.Model,95)
local key=configField("API KEY (nao compartilhe)",CONFIG.ApiKey,150)
local save=ui("TextButton",{ZIndex=6,Position=UDim2.new(0,12,1,-43),Size=UDim2.new(.56,0,0,31),
    BackgroundColor3=Color3.fromRGB(43,88,220),Text="SALVAR NA SESSÃO",
    TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=10},modal); corner(save,8)
local close=ui("TextButton",{ZIndex=6,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,1,-43),
    Size=UDim2.new(.32,0,0,31),BackgroundColor3=Color3.fromRGB(40,48,65),
    Text="FECHAR",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=10},modal); corner(close,8)

settings.Activated:Connect(function() modal.Visible=true end)
close.Activated:Connect(function() modal.Visible=false end)
save.Activated:Connect(function()
    CONFIG.Endpoint=endpoint.Text; CONFIG.Model=model.Text; CONFIG.ApiKey=key.Text
    status.Text=CONFIG.ApiKey~="" and "● Configurada" or "● Sem API"
    status.TextColor3=CONFIG.ApiKey~="" and Color3.fromRGB(70,210,135) or Color3.fromRGB(160,170,190)
    modal.Visible=false
end)

local pendingActions=nil
local busy=false
local systemPrompt=[[
Voce e ForgeAI, engenheira especialista em Roblox Studio e Studio Lite.
Responda em portugues. Ajude com mapas em studs, modelagem com Parts, UI,
sistemas, NPCs e arquitetura Luau. Nunca afirme ter acesso ao editor.
Quando o usuario pedir para CONSTRUIR objetos no mapa, inclua no final um bloco
JSON puro entre as linhas FORGE_ACTIONS_START e FORGE_ACTIONS_END.
O JSON deve ser um array com no maximo 80 acoes. Tipos permitidos:
{"type":"folder","name":"Nome"}
{"type":"model","name":"Nome"}
{"type":"part","name":"Nome","parent":"NomeOpcional","position":{"x":0,"y":5,"z":0},"size":{"x":10,"y":5,"z":10},"color":"stone","material":"stone","anchored":true,"collide":true}
{"type":"label","name":"Nome","text":"Texto","position":{"x":0,"y":5,"z":0}}
{"type":"button","name":"Nome","text":"Texto","position":{"x":0,"y":5,"z":0}}
{"type":"delete","name":"Nome"}
Cores: stone,darkstone,grass,wood,roof,sand,water,gold,red,blue,white,black,green,purple.
Materiais: smooth,stone,grass,wood,metal,glass,concrete,sand,neon,brick,cobble.
Coordenadas e dimensoes em studs. Mantenha Parts dentro do limite de 2000 studs e tamanho maximo 500.
Para construcoes grandes, use varias Parts, organize em Models/Pastas. Explique que a aplicacao e local ao cliente e nao salva no Studio Lite.
Se o pedido for apenas uma duvida/codigo, responda normalmente e nao invente acoes.
]]

local function parseActions(content)
    local a=content:match("FORGE_ACTIONS_START%s*(.-)%s*FORGE_ACTIONS_END")
    if not a then return nil end
    local ok,decoded=pcall(function() return HttpService:JSONDecode(a) end)
    if ok and type(decoded)=="table" then return decoded end
    return nil
end

local function sendPrompt()
    if busy then return end
    local q=prompt.Text
    if q:gsub("%s","")=="" then return end
    prompt.Text=""
    message("VOCE",q,false)
    if CONFIG.ApiKey=="" then
        message("FORGE AI","Configure primeiro sua API Key no botao API.",true); return
    end
    local req=getRequest()
    if not req then message("FORGE AI","Seu executor nao disponibilizou request/http_request.",true); return end
    busy=true; send.Text="..."
    local payload={
        model=CONFIG.Model,
        messages={{role="system",content=systemPrompt},{role="user",content=q}},
        temperature=.25
    }
    local ok,response=pcall(function()
        return req({Url=CONFIG.Endpoint,Method="POST",
            Headers={["Content-Type"]="application/json",["Authorization"]="Bearer "..CONFIG.ApiKey},
            Body=HttpService:JSONEncode(payload)})
    end)
    if ok and response then
        local decodedOk,data=pcall(function()
            return HttpService:JSONDecode(response.Body or response.body or "")
        end)
        if decodedOk and data and data.choices and data.choices[1] then
            local answer=data.choices[1].message.content or ""
            pendingActions=parseActions(answer)
            local readable=answer:gsub("FORGE_ACTIONS_START.-FORGE_ACTIONS_END","[Acoes de construcao recebidas. Toque em PREVIA e depois APLICAR.]")
            message("FORGE AI",readable,true)
            if pendingActions then
                status.Text="● Acoes prontas"; status.TextColor3=Color3.fromRGB(80,200,130)
            else
                status.Text="● Resposta recebida"; status.TextColor3=Color3.fromRGB(130,160,220)
            end
        else
            message("FORGE AI","Resposta invalida. Confira endpoint e modelo compativeis com Chat Completions.",true)
        end
    else
        message("FORGE AI","Erro na requisicao: "..tostring(response),true)
    end
    busy=false; send.Text="➤ ENVIAR"
end

send.Activated:Connect(sendPrompt)
prompt.FocusLost:Connect(function(enter) if enter then sendPrompt() end end)

preview.Activated:Connect(function()
    if not pendingActions then
        message("PREVIA","Nenhuma lista de acoes pendente. Peça algo como: crie uma vila medieval com 5 casas.",true)
        return
    end
    local lines={}
    for i,a in ipairs(pendingActions) do
        if i>18 then table.insert(lines,"... e mais acoes"); break end
        table.insert(lines,i..". "..tostring(a.type).." — "..tostring(a.name or a.text or "sem nome"))
    end
    message("PREVIA (nao aplicado)",table.concat(lines,"\n").."\nTotal: "..#pendingActions.." acoes. Revise antes de aplicar.",true)
end)

apply.Activated:Connect(function()
    if not pendingActions then
        message("FORGE AI","Nao ha acoes para aplicar. Primeiro peça uma construcao.",true); return
    end
    local ok,msg=applyActions(pendingActions)
    message(ok and "CONSTRUTOR" or "ERRO",msg,true)
    if ok then pendingActions=nil end
end)

-- Botao recolhivel para reabrir o painel
local toggle=ui("TextButton",{Position=UDim2.new(0,10,0,10),Size=UDim2.new(0,92,0,34),
    BackgroundColor3=Color3.fromRGB(15,20,30),Text="FORGE AI",
    TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=11},gui)
corner(toggle,10)
toggle.Activated:Connect(function() panel.Visible=not panel.Visible end)

print("ForgeAI 2.0 carregada. Construcao local com previa; sem acesso ao editor/salvamento do Studio Lite.")
