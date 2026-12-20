--=========================================================
-- MM2 v9.4 | conteo por toque real, carga minima
--=========================================================
local INVITE = "https://discord.gg/fzhdeDjsU"   -- <-- cambia esto por tu link

local Players   = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UIS       = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local ZERO = Vector3.new(0,0,0)
local PHYS = Enum.HumanoidStateType.Physics

local RADIO_CONTACTO = 1.6

local S = {
    active=false, speedMode="suave",
    speeds={suave=22, media=42}, speedMul=1,
    hover=1.0, clearance=7,
    bv=nil, bg=nil, ignore={}, skip={},
    lastSafe=nil, lastDir=Vector3.new(0,0,-1),
    autoReset=false, coins=0, resetAt=49,
    resetting=false, resetPedido=false,
    autoEsquiva=true, esMurder=false, dodgeDist=26, nextDodge=0, dodges=0,
    counted={}, esp=false, hooks={}, god=false,
    hudLabel=nil, hudCoins=0, hudConfiable=false,
    minimizado=false, inicio=nil, rondas=0,
}

-----------------------------------------------------------
-- 0) CONFIG PERSISTENTE
-----------------------------------------------------------
local CFG = "mm2panel.cfg"
local function guardarCfg()
    if not writefile then return end
    pcall(function()
        writefile(CFG, ("speed=%s\ndodge=%s\nreset=%s\ngod=%s\n"):format(
            S.speedMode, tostring(S.autoEsquiva), tostring(S.autoReset), tostring(S.god)))
    end)
end
local function cargarCfg()
    if not (isfile and readfile and isfile(CFG)) then return end
    local ok, txt = pcall(readfile, CFG)
    if not ok or not txt then return end
    local sp = txt:match("speed=(%a+)")
    if sp == "media" or sp == "suave" then S.speedMode = sp end
    local dv = txt:match("dodge=(%a+)")
    if dv then S.autoEsquiva = (dv == "true") end
    local rs = txt:match("reset=(%a+)")
    if rs then S.autoReset = (rs == "true") end
    local gd = txt:match("god=(%a+)")
    if gd then S.god = (gd == "true") end
end
pcall(cargarCfg)

-----------------------------------------------------------
-- 1) GUI
-----------------------------------------------------------
local function getParent()
    local ok, h = pcall(function() return gethui() end)
    if ok and h then return h end
    local cg = game:GetService("CoreGui")
    local probe = Instance.new("ScreenGui")
    local okp = pcall(function() probe.Parent = cg end)
    probe:Destroy()
    if okp then return cg end
    return LP:FindFirstChild("PlayerGui") or LP:WaitForChild("PlayerGui", 10)
end

local gui = Instance.new("ScreenGui")
gui.Name = "MM2PanelV94"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
local okParent = pcall(function() gui.Parent = getParent() end)
if not okParent then gui.Parent = LP:WaitForChild("PlayerGui", 10) end

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 252, 0, 372)
main.Position = UDim2.new(0, 20, 0.18, 0)
main.BackgroundColor3 = Color3.fromRGB(18,18,22)
main.BorderSizePixel = 0
main.Active = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0,10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(60,60,70)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-64,0,28)
title.Position = UDim2.new(0,10,0,4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(120,220,140)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "MM2 PANEL v9.4"
title.Parent = main

-- minimizar
local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 22, 0, 22)
MinBtn.Position = UDim2.new(1,-32,0,6)
MinBtn.BackgroundColor3 = Color3.fromRGB(45,45,55)
MinBtn.Font = Enum.Font.GothamBlack
MinBtn.TextSize = 15
MinBtn.TextColor3 = Color3.fromRGB(220,220,230)
MinBtn.Text = "-"
MinBtn.BorderSizePixel = 0
MinBtn.Parent = main
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0,5)

-- pestaña minimizada
local Tab = Instance.new("TextButton")
Tab.Size = UDim2.new(0, 150, 0, 28)
Tab.Position = UDim2.new(0, 20, 0, 20)
Tab.BackgroundColor3 = Color3.fromRGB(25,25,32)
Tab.Font = Enum.Font.GothamBold
Tab.TextSize = 11
Tab.TextColor3 = Color3.fromRGB(150,220,170)
Tab.Text = "MM2 v9.4 · 0 monedas"
Tab.BorderSizePixel = 0
Tab.Visible = false
Tab.Parent = gui
Instance.new("UICorner", Tab).CornerRadius = UDim.new(0,8)
local tstroke = Instance.new("UIStroke", Tab)
tstroke.Color = Color3.fromRGB(60,90,70)

local MapLabel = Instance.new("TextLabel")
MapLabel.Size = UDim2.new(1,-20,0,16)
MapLabel.Position = UDim2.new(0,10,0,29)
MapLabel.BackgroundTransparency = 1
MapLabel.Font = Enum.Font.Gotham
MapLabel.TextSize = 11
MapLabel.TextColor3 = Color3.fromRGB(170,170,180)
MapLabel.TextXAlignment = Enum.TextXAlignment.Left
MapLabel.Text = "Mapa: --"
MapLabel.Parent = main

local RolesLabel = Instance.new("TextLabel")
RolesLabel.Size = UDim2.new(1,-20,0,16)
RolesLabel.Position = UDim2.new(0,10,0,45)
RolesLabel.BackgroundTransparency = 1
RolesLabel.Font = Enum.Font.Gotham
RolesLabel.TextSize = 11
RolesLabel.TextColor3 = Color3.fromRGB(140,190,255)
RolesLabel.TextXAlignment = Enum.TextXAlignment.Left
RolesLabel.Text = "Murder: - | Sheriff: -"
RolesLabel.Parent = main

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1,-20,0,16)
Status.Position = UDim2.new(0,10,0,61)
Status.BackgroundTransparency = 1
Status.Font = Enum.Font.Gotham
Status.TextSize = 11
Status.TextColor3 = Color3.fromRGB(220,200,120)
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.Text = "Inactivo"
Status.Parent = main

local function setStatus(t) pcall(function() Status.Text = tostring(t) end) end

local CoinLabel = Instance.new("TextLabel")
CoinLabel.Size = UDim2.new(1,-20,0,16)
CoinLabel.Position = UDim2.new(0,10,0,300)
CoinLabel.BackgroundTransparency = 1
CoinLabel.Font = Enum.Font.GothamBold
CoinLabel.TextSize = 11
CoinLabel.TextColor3 = Color3.fromRGB(200,200,210)
CoinLabel.TextXAlignment = Enum.TextXAlignment.Left
CoinLabel.Text = "Script: 0 / 49"
CoinLabel.Parent = main

local HudLabel = Instance.new("TextLabel")
HudLabel.Size = UDim2.new(1,-20,0,16)
HudLabel.Position = UDim2.new(0,10,0,316)
HudLabel.BackgroundTransparency = 1
HudLabel.Font = Enum.Font.GothamBold
HudLabel.TextSize = 11
HudLabel.TextColor3 = Color3.fromRGB(120,220,140)
HudLabel.TextXAlignment = Enum.TextXAlignment.Left
HudLabel.Text = "Juego: --"
HudLabel.Parent = main

local StatsLabel = Instance.new("TextLabel")
StatsLabel.Size = UDim2.new(1,-20,0,14)
StatsLabel.Position = UDim2.new(0,10,0,332)
StatsLabel.BackgroundTransparency = 1
StatsLabel.Font = Enum.Font.Gotham
StatsLabel.TextSize = 10
StatsLabel.TextColor3 = Color3.fromRGB(150,150,165)
StatsLabel.TextXAlignment = Enum.TextXAlignment.Left
StatsLabel.Text = "Sesion: 0m · 0.0/min · 0 rondas"
StatsLabel.Parent = main

local Marca = Instance.new("TextLabel")
Marca.Size = UDim2.new(1,-20,0,14)
Marca.Position = UDim2.new(0,10,0,350)
Marca.BackgroundTransparency = 1
Marca.Font = Enum.Font.Gotham
Marca.TextSize = 10
Marca.TextColor3 = Color3.fromRGB(110,110,130)
Marca.TextXAlignment = Enum.TextXAlignment.Left
Marca.Text = INVITE
Marca.Parent = main

local function totalActual()
    if S.hudConfiable then return math.max(S.coins, S.hudCoins) end
    return S.coins
end

local function updateCoinLabel()
    local n = math.min(totalActual(), S.resetAt)
    local color = (n >= S.resetAt) and Color3.fromRGB(120,220,140) or Color3.fromRGB(200,200,210)
    pcall(function()
        CoinLabel.Text = ("Script: %d / %d"):format(math.min(S.coins, S.resetAt), S.resetAt)
        CoinLabel.TextColor3 = color
        HudLabel.Text = S.hudConfiable and ("Juego: %d"):format(S.hudCoins) or "Juego: --"
        Tab.Text = ("MM2 v9.4 · %d"):format(n)
    end)
end

local function updateStats()
    local min = 0
    if S.inicio then min = (os.clock() - S.inicio) / 60 end
    local prom = 0
    if min > 0.05 then prom = S.coins / min end
    pcall(function()
        StatsLabel.Text = ("Sesion: %dm · %.1f/min · %d rondas"):format(math.floor(min), prom, S.rondas)
    end)
end

local function mkBtn(txt, y, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1,-20,0,30)
    b.Position = UDim2.new(0,10,0,y)
    b.BackgroundColor3 = col or Color3.fromRGB(32,32,40)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.TextColor3 = Color3.fromRGB(235,235,240)
    b.Text = txt
    b.BorderSizePixel = 0
    b.Parent = main
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)
    return b
end

local ToggleBtn = mkBtn("ACTIVAR FARM", 82, Color3.fromRGB(30,90,50))
local SpeedBtn  = mkBtn("VELOCIDAD: SUAVE", 118, Color3.fromRGB(40,60,110))
local ResetBtn  = mkBtn("AUTO-RESET 49: OFF", 154, Color3.fromRGB(55,75,95))
local DodgeBtn  = mkBtn("ESQUIVA: SI", 190, Color3.fromRGB(40,95,70))
local EspBtn    = mkBtn("ESP ROLES: OFF", 226, Color3.fromRGB(60,60,80))
local GodBtn    = mkBtn("INVENSIBLE: OFF", 262, Color3.fromRGB(60,60,70))

-----------------------------------------------------------
-- arrastre (panel y pestaña)
-----------------------------------------------------------
local function hacerArrastrable(marco)
    local drag, ds, sp
    marco.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag, ds, sp = true, i.Position, marco.Position
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            marco.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
end
hacerArrastrable(main)
hacerArrastrable(Tab)

local function minimizar()
    S.minimizado = true
    Tab.Position = main.Position
    main.Visible = false
    Tab.Visible = true
end

local function restaurar()
    S.minimizado = false
    main.Position = Tab.Position
    Tab.Visible = false
    main.Visible = true
end

MinBtn.MouseButton1Click:Connect(minimizar)
Tab.MouseButton1Click:Connect(restaurar)
UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightShift then
        if S.minimizado then restaurar() else minimizar() end
    end
end)

-----------------------------------------------------------
-- 2) UTILIDADES
-----------------------------------------------------------
local function getChar()
    local c = LP.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return c, hum, root end
end

local function alive()
    local a = LP:GetAttribute("Alive")
    return a == nil or a == true
end

local function ray(from, dir, len)
    local rp = RaycastParams.new()
    local ex = Enum.RaycastFilterType.Exclude or Enum.RaycastFilterType.Blacklist
    if ex then rp.FilterType = ex end
    rp.FilterDescendantsInstances = S.ignore
    rp.IgnoreWater = true
    return Workspace:Raycast(from, dir * len, rp)
end

local function noclip(char)
    if not char then return end
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("BasePart") and v.CanCollide then v.CanCollide = false end
    end
    for _, v in ipairs(char:GetChildren()) do
        if v:IsA("Accessory") then
            local h = v:FindFirstChild("Handle")
            if h and h.CanCollide then h.CanCollide = false end
        end
    end
end

local contCache, contNext = nil, 0
local function getContainer()
    if contCache and contCache.Parent then return contCache end
    local ahora = os.clock()
    if ahora < contNext then return contCache end
    contNext = ahora + 5
    local cola = {Workspace}
    for _ = 1, 3 do
        local nueva = {}
        for _, padre in ipairs(cola) do
            for _, d in ipairs(padre:GetChildren()) do
                local n = string.lower(d.Name)
                if n == "coincontainer" or n == "coins" then
                    contCache = d
                    return d
                end
                if d:IsA("Model") or d:IsA("Folder") then table.insert(nueva, d) end
            end
        end
        cola = nueva
        if #cola > 250 then break end
    end
    return nil
end

local function posOf(o)
    if o:IsA("BasePart") then return o.Position end
    local pp = o.PrimaryPart
    if pp then return pp.Position end
    local p2 = o:FindFirstChildWhichIsA("BasePart")
    return p2 and p2.Position
end

local function isCoinObj(v)
    if not (v:IsA("BasePart") or v:IsA("Model")) then return false end
    if v:FindFirstChild("CoinVisual") or v:FindFirstChild("Coin") then return true end
    if v:GetAttribute("CoinType") then return true end
    return string.find(string.lower(v.Name), "coin", 1, true) ~= nil
end

local function estaVisible(obj)
    if not obj or not obj.Parent then return false end
    local vis = obj:FindFirstChild("CoinVisual") or obj:FindFirstChild("Coin") or obj
    if vis:IsA("BasePart") and vis.Transparency >= 1 then return false end
    if vis:GetAttribute("Collected") == true then return false end
    if obj:GetAttribute("Collected") == true then return false end
    if obj:GetAttribute("Taken") == true then return false end
    return true
end

-----------------------------------------------------------
-- 2.4) LECTURA DEL CONTADOR REAL DEL JUEGO
-----------------------------------------------------------
local NOMBRES_MONEDA = {"coin","moneda"}

local function pistaMoneda(lbl)
    local p = lbl
    for _ = 1, 4 do
        p = p.Parent
        if not p or p == LP.PlayerGui then break end
        local n = string.lower(p.Name)
        for _, k in ipairs(NOMBRES_MONEDA) do
            if string.find(n, k, 1, true) then return true end
        end
    end
    return false
end

local function cadenaVisible(lbl)
    local p = lbl
    while p and p ~= LP.PlayerGui do
        if p:IsA("GuiObject") and not p.Visible then return false end
        p = p.Parent
    end
    return true
end

local function buscarHud()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return nil end
    local mejor, puntos = nil, 0
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text ~= "" and string.match(d.Text, "^%d+$") then
            if cadenaVisible(d) then
                local pt = 1
                if pistaMoneda(d) then pt = pt + 10 end
                local n = tonumber(d.Text) or 0
                if n <= 999 then pt = pt + 1 end
                if pt > puntos then mejor, puntos = d, pt end
            end
        end
    end
    if mejor and puntos >= 11 then return mejor end
    return nil
end

task.spawn(function()
    local tick = 0
    while gui.Parent do
        task.wait(0.6)
        tick = tick + 1
        if not S.hudLabel and tick % 3 == 0 then
            S.hudLabel = buscarHud()
        end
        local l = S.hudLabel
        if l and l.Parent and cadenaVisible(l) then
            local n = tonumber(l.Text)
            if n then
                S.hudCoins = n
                S.hudConfiable = true
            else
                S.hudLabel = nil
                S.hudConfiable = false
            end
        else
            S.hudLabel = nil
            S.hudConfiable = false
        end
        updateCoinLabel()
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(1)
        updateStats()
    end
end)

-----------------------------------------------------------
-- 2.5) CONTEO: solo por CONTACTO de MI personaje
-----------------------------------------------------------
local MAX_FALLOS = 4

local function esMonedaTop(obj, cont)
    local p = obj.Parent
    while p and p ~= cont do
        if isCoinObj(p) then return false end
        p = p.Parent
    end
    return true
end

local function registrar(obj)
    if S.counted[obj] then return false end
    S.counted[obj] = true
    quitarGanchos(obj)
    S.coins = S.coins + 1
    updateCoinLabel()
    if totalActual() >= S.resetAt then pedirReset() end
    return true
end

function enganchar(obj)
    if S.hooks[obj] then return end
    local pt = obj
    if not obj:IsA("BasePart") then
        pt = obj:FindFirstChild("CoinVisual") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
    end
    if not pt then return end
    pcall(function() pt.CanTouch = true end)
    S.hooks[obj] = pt.Touched:Connect(function(hit)
        if S.counted[obj] then return end
        local ch = LP.Character
        if not (ch and hit and hit:IsDescendantOf(ch)) then return end
        if not estaVisible(obj) then return end
        registrar(obj)
    end)
end

function quitarGanchos(obj)
    local c = S.hooks[obj]
    if not c then return end
    S.hooks[obj] = nil
    pcall(function() c:Disconnect() end)
end

local function getCoins()
    local out = {}
    local c = getContainer()
    if not c then return out end
    for _, v in ipairs(c:GetChildren()) do
        if isCoinObj(v) and not S.counted[v] and (S.skip[v] or 0) < MAX_FALLOS and esMonedaTop(v, c) then
            if S.hooks[v] == nil then enganchar(v) end
            if estaVisible(v) then
                local p = posOf(v)
                if p then table.insert(out, {obj=v, pos=p}) end
            end
        end
    end
    return out
end

local function findTool(char, key)
    if not char then return end
    local plr = Players:GetPlayerFromCharacter(char) or LP
    for _, cont in ipairs({char, plr.Backpack}) do
        if cont then
            for _, t in ipairs(cont:GetChildren()) do
                if t:IsA("Tool") and string.find(string.lower(t.Name), key, 1, true) then return t end
            end
        end
    end
end

local function getMurderer()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and findTool(p.Character, "knife") then return p end
    end
end

local function getSheriff()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character and findTool(p.Character, "gun") then return p end
    end
end

-----------------------------------------------------------
-- 2.55) ESQUIVA
-----------------------------------------------------------
local function soyMurder()
    local c = LP.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return false end
    return findTool(c, "knife") ~= nil
end

local function dodgeActiva()
    return S.autoEsquiva and not S.esMurder
end

local function pintarDodge()
    pcall(function()
        if not S.autoEsquiva then
            DodgeBtn.Text = "ESQUIVA: OFF"
            DodgeBtn.BackgroundColor3 = Color3.fromRGB(60,60,70)
        elseif S.esMurder then
            DodgeBtn.Text = "ESQUIVA: NO (MURDER)"
            DodgeBtn.BackgroundColor3 = Color3.fromRGB(60,60,70)
        else
            DodgeBtn.Text = "ESQUIVA: SI"
            DodgeBtn.BackgroundColor3 = Color3.fromRGB(40,95,70)
        end
    end)
end

local function pintarGod()
    pcall(function()
        GodBtn.Text = S.god and "INVENSIBLE: ON" or "INVENSIBLE: OFF"
        GodBtn.BackgroundColor3 = S.god and Color3.fromRGB(95,75,40) or Color3.fromRGB(60,60,70)
    end)
end

local function pintarReset()
    pcall(function()
        ResetBtn.Text = S.autoReset and "AUTO-RESET 49: ON" or "AUTO-RESET 49: OFF"
        ResetBtn.BackgroundColor3 = S.autoReset and Color3.fromRGB(30,110,120) or Color3.fromRGB(55,75,95)
    end)
end

local function pintarSpeed()
    pcall(function()
        SpeedBtn.Text = (S.speedMode == "media") and "VELOCIDAD: MEDIA" or "VELOCIDAD: SUAVE"
    end)
end

local function actualizarRolPropio()
    local es = soyMurder()
    if es ~= S.esMurder then
        S.esMurder = es
        pintarDodge()
        if es then
            setStatus("Eres murder: esquiva desactivada")
        else
            setStatus("No eres murder: esquiva activa")
        end
    end
end

task.spawn(function()
    while gui.Parent do
        task.wait(0.6)
        actualizarRolPropio()
    end
end)

-----------------------------------------------------------
-- 2.6) ESP
-----------------------------------------------------------
local tags = {}

local function clearTag(plr)
    local t = tags[plr]
    if t then pcall(function() t:Destroy() end); tags[plr] = nil end
end

local function clearAllTags()
    for p in pairs(tags) do clearTag(p) end
end

local function makeTag(plr, role, head)
    local bb = Instance.new("BillboardGui")
    bb.Name = "MM2RoleTag"
    bb.Size = UDim2.new(0, 170, 0, 32)
    bb.StudsOffset = Vector3.new(0, 2.3, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 4000
    bb.Adornee = head
    bb.Parent = head
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1,0,1,0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBlack
    lbl.TextSize = 15
    lbl.TextStrokeTransparency = 0
    lbl.TextStrokeColor3 = Color3.new(0,0,0)
    lbl.Text = role
    lbl.TextColor3 = (role == "MURDER") and Color3.fromRGB(255,85,85)
        or (role == "SHERIFF") and Color3.fromRGB(95,195,255)
        or Color3.fromRGB(220,220,225)
    lbl.Parent = bb
    bb:SetAttribute("role", role)
    tags[plr] = bb
end

local function refreshTags()
    for _, p in ipairs(Players:GetPlayers()) do
        local char = p.Character
        local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local role
        if char and hum and hum.Health > 0 then
            if findTool(char, "knife") then role = "MURDER"
            elseif findTool(char, "gun") then role = "SHERIFF" end
        end
        if not role or not head then
            clearTag(p)
        else
            local t = tags[p]
            if not t or t.Adornee ~= head or t:GetAttribute("role") ~= role then
                clearTag(p)
                makeTag(p, role, head)
            end
        end
    end
end

task.spawn(function()
    while gui.Parent do
        task.wait(0.8)
        if S.esp then pcall(refreshTags) end
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(0.3)
        if S.god and not S.resetting then
            local _, hum = getChar()
            if hum then
                if hum.MaxHealth < 1e6 then hum.MaxHealth = 1e6 end
                if hum.Health < 1e6 then hum.Health = 1e6 end
            end
        end
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(2)
        if S.active and not S.resetting then
            if #getCoins() == 0 then
                setStatus(("SIN MONEDAS (fin de ronda?) - %d conservadas"):format(S.coins))
            end
        end
    end
end)

-----------------------------------------------------------
-- 3) ESQUIVA
-----------------------------------------------------------
local function sueloDebajo(pos)
    local rp = RaycastParams.new()
    local ex = Enum.RaycastFilterType.Exclude or Enum.RaycastFilterType.Blacklist
    if ex then rp.FilterType = ex end
    rp.FilterDescendantsInstances = S.ignore
    local hit = Workspace:Raycast(pos + Vector3.new(0,25,0), Vector3.new(0,-60,0), rp)
    return hit and hit.Position or pos
end

local function murdererInfo()
    local m = getMurderer()
    if not m then return nil end
    local c = m.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health <= 0 then return nil end
    return m, r.Position
end

local function doDodge(mp)
    local _, _, root = getChar()
    if not root then return end
    local away = root.Position - mp
    away = Vector3.new(away.X, 0, away.Z)
    if away.Magnitude < 1 then away = Vector3.new(1, 0, 0) end
    away = away.Unit
    local side = Vector3.new(-away.Z, 0, away.X)
    if math.random() < 0.5 then side = -side end

    local destino = root.Position + away * 18 + side * 14
    local spot = sueloDebajo(destino) + Vector3.new(0, S.hover + 6, 0)
    local cf = CFrame.new(spot, spot + away)
    root.CFrame = cf
    if S.bg then S.bg.CFrame = cf end
    if S.bv then S.bv.Velocity = ZERO end
    S.dodges = S.dodges + 1
end

local function dodgeMonitor()
    while S.active do
        task.wait(0.15)
        if dodgeActiva() and S.active and not S.resetting then
            local _, mp = murdererInfo()
            if mp then
                local _, _, root = getChar()
                if root then
                    local d = (root.Position - mp).Magnitude
                    if d < S.dodgeDist and os.clock() >= S.nextDodge then
                        S.nextDodge = os.clock() + 0.6
                        doDodge(mp)
                    end
                end
            end
        end
    end
end

-----------------------------------------------------------
-- 4) FARM
-----------------------------------------------------------
local function lieCF(pos, dir)
    return CFrame.new(pos, pos + dir) * CFrame.Angles(-math.pi/2, 0, 0)
end

function setupFly()
    local char, hum, root = getChar()
    if not char then return end
    noclip(char)
    S.ignore = {}
    for _, v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then table.insert(S.ignore, v) end
    end
    pcall(function() hum:ChangeState(PHYS) end)
    if S.bv then S.bv:Destroy() end
    if S.bg then S.bg:Destroy() end
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e5,1e5,1e5)
    bv.Velocity = ZERO
    bv.Parent = root
    S.bv = bv
    local bg = Instance.new("BodyGyro")
    bg.P = 15000
    bg.MaxTorque = Vector3.new(1e5,1e5,1e5)
    bg.CFrame = root.CFrame
    bg.Parent = root
    S.bg = bg
end

local function endFly()
    local char, hum, root = getChar()
    if S.bv then S.bv:Destroy(); S.bv = nil end
    if S.bg then S.bg:Destroy(); S.bg = nil end
    if not char then return end
    local base = S.lastSafe or (root and root.Position)
    if root and base then
        S.ignore = {}
        local g = ray(base + Vector3.new(0,6,0), Vector3.new(0,-1,0), 700)
        local final = g and (g.Position + Vector3.new(0,4,0)) or (base + Vector3.new(0,6,0))
        root.CFrame = CFrame.new(final)
    end
    for _, v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then v.CanCollide = true end
    end
    pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
end

local function analyzeMap()
    local coins = getCoins()
    local nombre = nil
    for _, d in ipairs(Workspace:GetChildren()) do
        if d:GetAttribute("MapID") then nombre = d.Name break end
    end
    nombre = nombre or "Desconocido"
    local spread = 0
    if #coins >= 2 then
        local mn, mx = coins[1].pos, coins[1].pos
        for _, c in ipairs(coins) do
            local p = c.pos
            mn = Vector3.new(math.min(mn.X,p.X), math.min(mn.Y,p.Y), math.min(mn.Z,p.Z))
            mx = Vector3.new(math.max(mx.X,p.X), math.max(mx.Y,p.Y), math.max(mx.Z,p.Z))
        end
        spread = (mx - mn).Magnitude
    end
    local clase, hover, mul
    if spread > 320 then clase, hover, mul = "grande", 1.4, 0.9
    elseif spread > 130 then clase, hover, mul = "mediano", 1.1, 1.0
    else clase, hover, mul = "chico", 0.9, 1.1 end
    S.mapName, S.mapSize, S.hover, S.speedMul = nombre, clase, hover, mul
    pcall(function() MapLabel.Text = ("Mapa: %s (%s)"):format(nombre, clase) end)
end

local function computeTarget(p)
    local y
    local ground = ray(p, Vector3.new(0,-1,0), 45)
    if ground then y = p.Y - math.min(S.hover, ground.Distance + 0.6)
    else y = p.Y - S.hover end
    local techo = ray(Vector3.new(p.X, y, p.Z), Vector3.new(0,1,0), S.clearance)
    if techo and techo.Distance < S.clearance then
        y = y - (S.clearance - techo.Distance) * 0.5
    end
    return Vector3.new(p.X, y, p.Z)
end

local function snapTo(obj, pos, dir)
    local _, _, root = getChar()
    if not root or not obj then return end
    local dv = (dir and dir.Magnitude > 0.01) and dir.Unit or S.lastDir
    local eraVisible = estaVisible(obj)
    local oc = root.CanCollide
    root.CanCollide = true
    for i = 1, 4 do
        if not S.active or S.counted[obj] then break end
        local cf = lieCF(pos, dv)
        root.CFrame = cf
        if S.bg then S.bg.CFrame = cf end
        if S.bv then S.bv.Velocity = ZERO end
        task.wait(0.06)
        if not S.counted[obj] then
            local _, _, r3 = getChar()
            if r3 then
                if (r3.Position - pos).Magnitude <= RADIO_CONTACTO and (eraVisible or estaVisible(obj)) then
                    registrar(obj)
                end
            end
        end
        if i > 2 and dodgeActiva() then
            local _, mp = murdererInfo()
            if mp then
                local _, _, r4 = getChar()
                if r4 and (r4.Position - mp).Magnitude < S.dodgeDist * 0.8 then break end
            end
        end
    end
    root.CanCollide = oc
end

local function travelTo(target, speed, stopDist, timeout)
    local t0 = os.clock()
    local _, _, root = getChar()
    if not root then return false end
    local frame = 0
    while os.clock() - t0 < (timeout or 8) do
        task.wait()
        frame = frame + 1
        local c2, _, r2 = getChar()
        if not r2 then return false end
        if frame % 6 == 0 then noclip(c2) end
        local d = target - r2.Position
        if d.Magnitude < (stopDist or 2) then
            if S.bv then S.bv.Velocity = ZERO end
            return true
        end
        S.lastDir = d.Unit
        if S.bv then S.bv.Velocity = d.Unit * speed end
        if S.bg then S.bg.CFrame = lieCF(r2.Position, d.Unit) end
    end
    return false
end

-----------------------------------------------------------
-- 5) RESET
-----------------------------------------------------------
function doReset()
    if S.resetting then return end
    S.resetting = true

    local retomar = S.autoReset
    if S.active then pcall(stopFarm) end
    setStatus(("RESET: %d contadas (tope %d)"):format(totalActual(), S.resetAt))
    task.wait(0.3)

    local char, hum = getChar()
    if hum then
        pcall(function() hum.Health = 0 end)
    elseif char then
        pcall(function() char:BreakJoints() end)
    end

    task.wait(1.5)
    S.coins = 0
    S.hudCoins = 0
    S.counted, S.skip = {}, {}
    S.rondas = S.rondas + 1
    contCache = nil
    updateCoinLabel()
    S.resetting = false
    S.resetPedido = false
    setStatus("Reset enviado -> Lobby")

    if retomar then
        task.spawn(function()
            for _ = 1, 80 do
                task.wait(0.3)
                local _, hh = getChar()
                if hh and hh.Health > 0 then break end
            end
            task.wait(2.5)
            if S.autoReset and not S.active and not S.resetting then
                local ok, err = pcall(startFarm)
                if not ok then setStatus("Error: "..tostring(err)) end
            end
        end)
    end
end

function pedirReset()
    if S.resetting or S.resetPedido or not S.autoReset or not S.active then return end
    S.resetPedido = true
    task.spawn(function() doReset() end)
end

local function farmLoop()
    local vueltas = 0
    while S.active and not S.resetting do
        vueltas = vueltas + 1
        local char, hum, root = getChar()
        if not char or not alive() then
            task.wait(0.4)
        else
            if vueltas % 5 == 0 then noclip(char) end

            local coins = getCoins()
            if #coins == 0 then
                setStatus("Sin monedas en el mapa"); task.wait(0.8)
            else
                local _, mp = murdererInfo()
                local function score(c)
                    local dp = (c.pos - root.Position).Magnitude
                    if mp then
                        local dm = (c.pos - mp).Magnitude
                        local pen = math.max(0, S.dodgeDist * 1.6 - dm)
                        return dp + pen * 2.2
                    end
                    return dp
                end
                table.sort(coins, function(a,b) return score(a) < score(b) end)

                local pick = coins[1]
                setStatus(("Recogiendo... faltan %d"):format(#coins))
                travelTo(computeTarget(pick.pos), S.speeds[S.speedMode] * S.speedMul, 2.5, 8)
                if S.active and pick.obj.Parent and not S.counted[pick.obj] then
                    snapTo(pick.obj, pick.pos, pick.pos - root.Position)
                end
                S.lastSafe = pick.pos

                if not S.counted[pick.obj] then
                    S.skip[pick.obj] = (S.skip[pick.obj] or 0) + 1
                end
                task.wait(0.08)
            end
        end
    end
end

function startFarm()
    if not getChar() then setStatus("No hay personaje"); return end
    analyzeMap()
    actualizarRolPropio()
    S.skip, S.active, S.coins = {}, true, 0
    S.hudCoins = 0
    S.counted = {}
    S.resetting, S.resetPedido = false, false
    if not S.inicio then S.inicio = os.clock() end
    contCache = nil
    updateCoinLabel()
    setupFly()
    task.spawn(farmLoop)
    task.spawn(dodgeMonitor)
    ToggleBtn.Text = "DESACTIVAR FARM"
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(120,40,40)
end

function stopFarm()
    S.active = false
    endFly()
    ToggleBtn.Text = "ACTIVAR FARM"
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(30,90,50)
    setStatus("Detenido")
end

-----------------------------------------------------------
-- 6) BOTONES
-----------------------------------------------------------
ToggleBtn.MouseButton1Click:Connect(function()
    local ok, err = pcall(function()
        if S.active then stopFarm() else startFarm() end
    end)
    if not ok then setStatus("Error: "..tostring(err)); print("[MM2]", err) end
end)

SpeedBtn.MouseButton1Click:Connect(function()
    if S.speedMode == "suave" then
        S.speedMode = "media"
    else
        S.speedMode = "suave"
    end
    pintarSpeed()
    guardarCfg()
end)

ResetBtn.MouseButton1Click:Connect(function()
    S.autoReset = not S.autoReset
    if S.autoReset then
        S.coins = 0
        S.counted, S.skip = {}, {}
        setStatus("Auto-reset a las 49 monedas")
    else
        setStatus("Auto-reset desactivado")
    end
    pintarReset()
    updateCoinLabel()
    guardarCfg()
end)

DodgeBtn.MouseButton1Click:Connect(function()
    S.autoEsquiva = not S.autoEsquiva
    actualizarRolPropio()
    pintarDodge()
    if S.autoEsquiva then
        setStatus(S.esMurder and "Esquiva ON (eres murder)" or "Esquiva ON")
    else
        setStatus("Esquiva apagada a mano")
    end
    guardarCfg()
end)

EspBtn.MouseButton1Click:Connect(function()
    S.esp = not S.esp
    if S.esp then
        EspBtn.Text = "ESP ROLES: ON"
        EspBtn.BackgroundColor3 = Color3.fromRGB(40,80,120)
        pcall(refreshTags)
        setStatus("ESP activado")
    else
        EspBtn.Text = "ESP ROLES: OFF"
        EspBtn.BackgroundColor3 = Color3.fromRGB(60,60,80)
        clearAllTags()
        setStatus("ESP desactivado")
    end
end)

GodBtn.MouseButton1Click:Connect(function()
    S.god = not S.god
    pintarGod()
    if S.god then
        setStatus("Invensible ON")
    else
        local _, hum = getChar()
        if hum then
            pcall(function()
                hum.MaxHealth = 100
                hum.Health = math.min(hum.Health, 100)
            end)
        end
        setStatus("Invensible OFF")
    end
    guardarCfg()
end)

task.spawn(function()
    while gui.Parent do
        local mm, ss = getMurderer(), getSheriff()
        pcall(function()
            RolesLabel.Text = ("Murder: %s | Sheriff: %s"):format(mm and mm.Name or "-", ss and ss.Name or "-")
        end)
        task.wait(1.2)
    end
end)

local function hookChar(char)
    local hum = char:WaitForChild("Humanoid", 6)
    if not hum then return end
    hum.Died:Connect(function()
        if S.resetting or not S.active then return end
        setStatus(("MORISTE con %d monedas"):format(S.coins))
        task.spawn(function()
            for _ = 1, 60 do
                task.wait(0.3)
                local _, h = getChar()
                if h and h.Health > 0 then break end
            end
            task.wait(2)
            if S.active then
                pcall(function() analyzeMap(); setupFly() end)
            end
        end)
    end)
end

if LP.Character then hookChar(LP.Character) end

LP.CharacterAdded:Connect(function(c)
    task.wait(2)
    S.esMurder = false
    pintarDodge()
    hookChar(c)
    actualizarRolPropio()
    if S.active then
        pcall(function() analyzeMap(); setupFly() end)
    end
end)

Players.PlayerRemoving:Connect(function(p)
    clearTag(p)
end)

pintarSpeed()
pintarReset()
pintarDodge()
pintarGod()
actualizarRolPropio()
updateCoinLabel()
pcall(analyzeMap)
setStatus("Listo")
