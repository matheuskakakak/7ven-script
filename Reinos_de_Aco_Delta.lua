-- REINOS DE ACO - CLIENT BUILD PARA DELTA EXECUTOR
-- Aviso: tudo criado por este script existe somente no seu cliente.
-- Nao cria um jogo publicado nem altera/salva o projeto no Studio Lite.
-- Execute uma vez em um jogo proprio/ambiente de teste.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = workspace:FindFirstChild("ReinosDeAco_CLIENTE")
if old then old:Destroy() end
local oldGui = playerGui:FindFirstChild("ReinosDeAcoUI")
if oldGui then oldGui:Destroy() end

local root = Instance.new("Folder")
root.Name = "ReinosDeAco_CLIENTE"
root.Parent = workspace

local function part(name, size, cf, color, material, parent)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Anchored = true
    p.Color = color
    p.Material = material or Enum.Material.Slate
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent or root
    return p
end

local function block(name, x,y,z, sx,sy,sz, color, mat)
    return part(name, Vector3.new(sx,sy,sz), CFrame.new(x,y,z), color, mat)
end

-- Ambiente
Lighting.ClockTime = 16.4
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(115,125,145)
Lighting.OutdoorAmbient = Color3.fromRGB(145,155,170)
Lighting.FogColor = Color3.fromRGB(180,195,205)
Lighting.FogEnd = 1800

block("Terreno principal",0,-5,0,1800,10,1800,Color3.fromRGB(74,112,68),Enum.Material.Grass)
-- Estradas cruzando a regiao
block("Estrada norte-sul",0,0,0,90,1,1700,Color3.fromRGB(119,100,77),Enum.Material.Ground)
block("Estrada leste-oeste",0,0,0,1700,1,90,Color3.fromRGB(119,100,77),Enum.Material.Ground)
-- Rio e pontes
block("Rio",430,-1,0,115,2,1550,Color3.fromRGB(45,125,165),Enum.Material.Glass)
block("Ponte de pedra",430,3,0,155,8,100,Color3.fromRGB(115,112,105),Enum.Material.Cobblestone)

-- Montanhas nas bordas
for i=1,34 do
    local a=(i/34)*math.pi*2
    local r=760+math.random(-35,35)
    local x,z=math.cos(a)*r,math.sin(a)*r
    local h=math.random(90,190)
    local m=block("Montanha "..i,x,h/2-2,z,math.random(90,150),h,math.random(90,150),
        Color3.fromRGB(85,91,94),Enum.Material.Rock)
    m.Shape=Enum.PartType.Ball
end

-- Florestas
for i=1,105 do
    local x,z=math.random(-690,690),math.random(-690,690)
    if math.abs(x)>100 and math.abs(z)>100 and math.abs(x-430)>100 then
        local trunk=block("Tronco",x,9,z,7,18,7,Color3.fromRGB(91,59,35),Enum.Material.Wood)
        local crown=block("Copa",x,25,z,27,30,27,Color3.fromRGB(35,100+math.random(0,25),52),Enum.Material.Grass)
        crown.Shape=Enum.PartType.Ball
    end
end

-- Castelo central: muralhas, torres, portao e bandeiras
local stone=Color3.fromRGB(133,137,143)
block("Patio do castelo",0,2,0,310,5,270,Color3.fromRGB(145,132,105),Enum.Material.Cobblestone)
block("Muralha frontal",0,22,-140,310,40,14,stone,Enum.Material.Cobblestone)
block("Muralha traseira",0,22,140,310,40,14,stone,Enum.Material.Cobblestone)
block("Muralha esquerda",-155,22,0,14,40,280,stone,Enum.Material.Cobblestone)
block("Muralha direita",155,22,0,14,40,280,stone,Enum.Material.Cobblestone)
for _,pos in ipairs({{-145,-130},{145,-130},{-145,130},{145,130}}) do
    local x,z=pos[1],pos[2]
    block("Torre",x,42,z,38,80,38,Color3.fromRGB(110,115,123),Enum.Material.Cobblestone)
    block("Telhado da torre",x,88,z,48,12,48,Color3.fromRGB(70,45,40),Enum.Material.Slate)
end
block("Portao",0,19,-140,72,34,18,Color3.fromRGB(83,55,37),Enum.Material.WoodPlanks)
block("Sala do trono",0,27,55,110,50,90,Color3.fromRGB(155,157,164),Enum.Material.Cobblestone)
block("Telhado sala",0,55,55,125,9,105,Color3.fromRGB(70,42,38),Enum.Material.Slate)

-- Vila e casas
local function house(x,z,name)
    block(name.." paredes",x,12,z,54,24,48,Color3.fromRGB(205,190,155),Enum.Material.WoodPlanks)
    block(name.." telhado",x,28,z,65,10,58,Color3.fromRGB(105,54,43),Enum.Material.Slate)
    block(name.." porta",x,7,z-24,12,14,2,Color3.fromRGB(75,45,28),Enum.Material.Wood)
end
house(-260,-220,"Casa da vila")
house(-340,-220,"Casa do mercador")
house(-260,-300,"Casa do ferreiro")
house(260,220,"Estalagem")
house(340,220,"Casa do cavaleiro")

-- Bancas e pontos de interesse
block("Balcao do ferreiro",-260,6,-345,70,12,22,Color3.fromRGB(75,54,42),Enum.Material.Wood)
block("Bigorna",-260,16,-375,26,10,18,Color3.fromRGB(65,68,72),Enum.Material.Metal)
block("Forja",-215,8,-375,25,16,25,Color3.fromRGB(90,48,32),Enum.Material.Brick)
block("Bau do tesouro",75,7,75,18,14,14,Color3.fromRGB(130,83,30),Enum.Material.Wood)
block("Arena",560,2,500,240,5,220,Color3.fromRGB(130,105,75),Enum.Material.Sand)
for i=1,12 do
    local a=i*math.pi/6
    local x,z=560+math.cos(a)*125,500+math.sin(a)*115
    block("Tocha",x,12,z,4,24,4,Color3.fromRGB(70,55,40),Enum.Material.Wood)
    block("Chama",x,26,z,7,8,7,Color3.fromRGB(255,145,45),Enum.Material.Neon).Shape=Enum.PartType.Ball
end

-- Ruinas e cavernas ao norte
block("Entrada da caverna",-520,18,-520,100,36,70,Color3.fromRGB(55,58,61),Enum.Material.Rock)
block("Interior escuro",-520,5,-480,70,10,70,Color3.fromRGB(25,28,31),Enum.Material.Slate)
for i=1,18 do
    local x,z=math.random(-680,-400),math.random(-650,-400)
    block("Rocha",x,math.random(8,25),z,math.random(12,35),math.random(16,45),math.random(12,35),
        Color3.fromRGB(90,94,98),Enum.Material.Rock)
end

-- Interface
local gui=Instance.new("ScreenGui")
gui.Name="ReinosDeAcoUI"; gui.ResetOnSpawn=false; gui.Parent=playerGui
local function ui(class,props,parent)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local function corner(o)
    ui("UICorner",{CornerRadius=UDim.new(0,12)},o)
end
local panel=ui("Frame",{Size=UDim2.fromScale(.72,.72),Position=UDim2.fromScale(.14,.14),
    BackgroundColor3=Color3.fromRGB(18,22,28),BackgroundTransparency=.06},gui); corner(panel)
ui("UIStroke",{Color=Color3.fromRGB(177,139,75),Thickness=2},panel)
ui("TextLabel",{Size=UDim2.new(1,0,0,65),BackgroundTransparency=1,Text="REINOS DE AÇO",
    TextColor3=Color3.fromRGB(231,197,125),Font=Enum.Font.GothamBlack,TextScaled=true},panel)
local subtitle=ui("TextLabel",{Position=UDim2.new(0,15,0,65),Size=UDim2.new(1,-30,0,34),
    BackgroundTransparency=1,Text="Explore • lute • forje sua lenda",TextColor3=Color3.fromRGB(210,215,220),
    Font=Enum.Font.Gotham,TextScaled=true},panel)
local info=ui("TextLabel",{Position=UDim2.new(.08,0,.78,0),Size=UDim2.new(.84,0,0,45),
    BackgroundTransparency=1,Text="Classe: nenhuma  |  Moedas: 250",TextColor3=Color3.new(1,1,1),
    Font=Enum.Font.GothamBold,TextScaled=true},panel)

local chosen="Nenhuma"
local coins=250
local function button(text,y,callback)
    local b=ui("TextButton",{Position=UDim2.new(.18,0,0,y),Size=UDim2.new(.64,0,0,48),
        BackgroundColor3=Color3.fromRGB(102,73,43),TextColor3=Color3.new(1,1,1),
        Text=text,Font=Enum.Font.GothamBold,TextScaled=true},panel)
    corner(b); b.Activated:Connect(callback); return b
end
local function refresh()
    info.Text="Classe: "..chosen.."  |  Moedas: "..coins
end
button("PLAY",115,function()
    panel.Visible=false
    local char=player.Character or player.CharacterAdded:Wait()
    local hrp=char:WaitForChild("HumanoidRootPart")
    hrp.CFrame=CFrame.new(0,8,-40)
end)
button("ROULETA DE CLASSES",172,function()
    local classes={"Ferreiro","Cavaleiro"}
    chosen=classes[math.random(1,#classes)]
    refresh()
    subtitle.Text="A roleta escolheu: "..chosen
end)
button("LOJA DE ESPADAS",229,function()
    if chosen=="Ferreiro" then
        if coins>=100 then
            coins-=100; refresh()
            local tool=Instance.new("Tool"); tool.Name="Espada do Ferreiro"; tool.RequiresHandle=true
            local h=Instance.new("Part"); h.Name="Handle"; h.Size=Vector3.new(1,4,1)
            h.Material=Enum.Material.Metal; h.Color=Color3.fromRGB(190,195,205); h.Parent=tool
            tool.Parent=player:WaitForChild("Backpack")
            subtitle.Text="Espada comprada! Equipar pela mochila."
        else subtitle.Text="Moedas insuficientes." end
    elseif chosen=="Cavaleiro" then
        subtitle.Text="Cavaleiro: espada inicial liberada em uma versao de servidor."
    else subtitle.Text="Gire a roleta e escolha uma classe primeiro." end
end)
button("AJUSTES / FECHAR MENU",286,function()
    panel.Visible=false
end)
local reopen=ui("TextButton",{Position=UDim2.new(0,12,0,12),Size=UDim2.new(0,150,0,42),
    BackgroundColor3=Color3.fromRGB(30,35,43),Text="MENU",TextColor3=Color3.new(1,1,1),
    Font=Enum.Font.GothamBold,TextScaled=true},gui); corner(reopen)
reopen.Activated:Connect(function() panel.Visible=not panel.Visible end)

-- Marcadores visuais simples para pontos de interesse
local function marker(text,pos,color)
    local p=block("Marcador "..text,pos.X,7,pos.Z,3,3,3,color,Enum.Material.Neon)
    p.Transparency=.15
end
marker("Vila",Vector3.new(-260,0,-220),Color3.fromRGB(255,210,100))
marker("Arena",Vector3.new(560,0,500),Color3.fromRGB(220,80,70))

print("Reinos de Aco carregado localmente. O mapa e a UI sao apenas do seu cliente.")
