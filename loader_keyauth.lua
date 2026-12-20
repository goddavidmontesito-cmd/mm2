--[[=========================================================
    MM2 Coin Farmer v9.5 — Loader con KeyAuth
    App: Aplicación de Davibaez  |  Ver: 1.0
=========================================================]]

local CONFIG = {
    Name      = "Davibaez's Application",
    OwnerId   = "Fm7q2Eg5SH",
    Version   = "1.0",
    URL       = "https://raw.githubusercontent.com/goddavidmontesito-cmd/mm2/refs/heads/main/x7k2q.lua",
    Api       = "https://keyauth.win/api/1.1/?",
}

local HttpService = game:GetService("HttpService")
local Players     = game:GetService("Players")
local LP          = Players.LocalPlayer

local KEYFILE = "mm2key.txt"
local SESSION = nil
local CUENTA  = nil

local VERDE    = Color3.fromRGB(120, 220, 140)
local VERMELHO = Color3.fromRGB(235, 120, 120)
local AMARILLO = Color3.fromRGB(235, 205, 120)
local GRIS     = Color3.fromRGB(150, 150, 165)

local function enc(s)
    s = tostring(s)
    local ok, r = pcall(function() return HttpService:UrlEncode(s) end)
    if ok and r then return r end
    return (s:gsub("[^%w%-%._~]", function(c) return string.format("%%%02X", string.byte(c)) end))
end

local function request(params)
    local q = {}
    for k, v in pairs(params) do table.insert(q, k .. "=" .. enc(v)) end
    table.insert(q, "name=" .. enc(CONFIG.Name))
    table.insert(q, "ownerid=" .. enc(CONFIG.OwnerId))
    table.insert(q, "ver=" .. enc(CONFIG.Version))

    local body
    local ok = pcall(function() body = game:HttpGet(CONFIG.Api .. table.concat(q, "&")) end)
    if not ok or not body then return nil end

    local ok2, decoded = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok2 then return nil end
    return decoded
end

local function miHwid()
    local ok, id = pcall(function()
        return game:GetService("RbxAnalyticsService"):GetClientId()
    end)
    if ok and id and #tostring(id) > 8 then return tostring(id) end
    return "UID" .. tostring(LP.UserId)
end

local function parseDate(s)
    if not s or s == "" then return nil end
    local y, mo, d, h, mi, se = s:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)[T ](%d%d):(%d%d):(%d%d)")
    if not y then return nil end
    return os.time({
        year = tonumber(y), month = tonumber(mo), day = tonumber(d),
        hour = tonumber(h), min = tonumber(mi), sec = tonumber(se),
    })
end

-- devuelve: valido, dias(numero o nil), texto
local function checkSubs(data)
    local subs = data.info and data.info.subscriptions
    if not subs or #subs == 0 then return true, nil, "sin nivel asignado" end

    local mejor = 0
    for _, sub in pairs(subs) do
        local exp = parseDate(sub.expiry)
        if exp then
            local resta = exp - os.time()
            if resta > mejor then mejor = resta end
        else
            return true, nil, "lifetime"
        end
    end

    if mejor <= 0 then return false, 0, "VENCIDA" end
    local dias = math.floor(mejor / 86400)
    if dias <= 0 then return true, 0, math.floor(mejor / 3600) .. " horas restantes" end
    return true, dias, dias .. " dias restantes"
end

local function traducir(msg)
    msg = tostring(msg or "error")
    local m = msg:lower()
    if m:find("expired") then return "KEY VENCIDA" end
    if m:find("hwid") or m:find("hardware") then return "HWID NO COINCIDE" end
    if m:find("banned") then return "KEY BANEADA" end
    if m:find("already") then return "KEY YA EN USO" end
    if m:find("not found") or m:find("invalid") then return "KEY INVALIDA" end
    return msg
end

local HWID = miHwid()

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "MM2Loader"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5000
gui.Parent = (function()
    local ok, h = pcall(function() return gethui() end)
    if ok and h then return h end
    return LP:WaitForChild("PlayerGui")
end)()

local marco = Instance.new("Frame")
marco.Size = UDim2.new(0, 300, 0, 240)
marco.Position = UDim2.new(0.5, -150, 0.32, 0)
marco.BackgroundColor3 = Color3.fromRGB(16,16,20)
marco.BorderSizePixel = 0
marco.Parent = gui
Instance.new("UICorner", marco).CornerRadius = UDim.new(0,10)
local st = Instance.new("UIStroke", marco)
st.Color = Color3.fromRGB(55,55,68)

local titulo = Instance.new("TextLabel")
titulo.Size = UDim2.new(1,-20,0,26)
titulo.Position = UDim2.new(0,10,0,8)
titulo.BackgroundTransparency = 1
titulo.Font = Enum.Font.GothamBlack
titulo.TextSize = 14
titulo.TextColor3 = VERDE
titulo.TextXAlignment = Enum.TextXAlignment.Left
titulo.Text = "MM2 Coin Farmer v9.5"
titulo.Parent = marco

local info = Instance.new("TextLabel")
info.Size = UDim2.new(1,-20,0,30)
info.Position = UDim2.new(0,10,0,34)
info.BackgroundTransparency = 1
info.Font = Enum.Font.Gotham
info.TextSize = 10
info.TextColor3 = GRIS
info.TextXAlignment = Enum.TextXAlignment.Left
info.TextWrapped = true
info.Text = "Pega tu key. Si no tenes, mandale el HWID de abajo al vendedor."
info.Parent = marco

local function setEstado(txt, color)
    info.Text = txt
    info.TextColor3 = color or GRIS
end

local caja = Instance.new("TextBox")
caja.Size = UDim2.new(1,-20,0,30)
caja.Position = UDim2.new(0,10,0,68)
caja.BackgroundColor3 = Color3.fromRGB(28,28,36)
caja.BorderSizePixel = 0
caja.Font = Enum.Font.Code
caja.TextSize = 13
caja.TextColor3 = Color3.fromRGB(230,230,240)
caja.PlaceholderText = "XXXX-XXXX-XXXX-XXXX"
caja.Text = ""
caja.ClearTextOnFocus = false
caja.Parent = marco
Instance.new("UICorner", caja).CornerRadius = UDim.new(0,6)

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(1,-20,0,30)
btn.Position = UDim2.new(0,10,0,104)
btn.BackgroundColor3 = Color3.fromRGB(30,90,50)
btn.BorderSizePixel = 0
btn.Font = Enum.Font.GothamBold
btn.TextSize = 13
btn.TextColor3 = Color3.fromRGB(235,235,240)
btn.Text = "VALIDAR Y EJECUTAR"
btn.Parent = marco
Instance.new("UICorner", btn).CornerRadius = UDim.new(0,6)

local btnRenovar = Instance.new("TextButton")
btnRenovar.Size = UDim2.new(1,-20,0,26)
btnRenovar.Position = UDim2.new(0,10,0,140)
btnRenovar.BackgroundColor3 = Color3.fromRGB(45,45,60)
btnRenovar.BorderSizePixel = 0
btnRenovar.Font = Enum.Font.GothamBold
btnRenovar.TextSize = 11
btnRenovar.TextColor3 = Color3.fromRGB(200,200,220)
btnRenovar.Text = "CANJEAR / RENOVAR KEY"
btnRenovar.Parent = marco
Instance.new("UICorner", btnRenovar).CornerRadius = UDim.new(0,6)

local contador = Instance.new("TextLabel")
contador.Size = UDim2.new(1,-20,0,18)
contador.Position = UDim2.new(0,10,0,170)
contador.BackgroundTransparency = 1
contador.Font = Enum.Font.GothamBold
contador.TextSize = 11
contador.TextColor3 = GRIS
contador.TextXAlignment = Enum.TextXAlignment.Left
contador.Text = "Dias restantes: —"
contador.Parent = marco

local hw = Instance.new("TextButton")
hw.Size = UDim2.new(1,-20,0,26)
hw.Position = UDim2.new(0,10,0,192)
hw.BackgroundColor3 = Color3.fromRGB(32,32,42)
hw.BorderSizePixel = 0
hw.Font = Enum.Font.Code
hw.TextSize = 10
hw.TextColor3 = Color3.fromRGB(160,190,255)
hw.Text = "HWID: " .. HWID .. "  (copiar)"
hw.Parent = marco
Instance.new("UICorner", hw).CornerRadius = UDim.new(0,6)

local function pintarContador(dias)
    if dias == nil then
        contador.Text = "Dias restantes: ∞"
        contador.TextColor3 = VERDE
    elseif dias <= 0 then
        contador.Text = "Dias restantes: 0"
        contador.TextColor3 = VERMELHO
    else
        contador.Text = "Dias restantes: " .. dias
        contador.TextColor3 = dias <= 3 and AMARILLO or VERDE
    end
end

hw.MouseButton1Click:Connect(function()
    if setclipboard then
        pcall(setclipboard, HWID)
        hw.Text = "HWID copiado"
        task.delay(1.5, function() hw.Text = "HWID: " .. HWID .. "  (copiar)" end)
    end
end)

local function ejecutar()
    local ok, codigo = pcall(function()
        return game:HttpGet(CONFIG.URL .. "?t=" .. tostring(os.time()))
    end)
    if not ok or not codigo or #codigo < 200 then
        btn.Text = "ERROR AL DESCARGAR"
        btn.BackgroundColor3 = Color3.fromRGB(110,40,40)
        return
    end
    local f, err = loadstring(codigo)
    if not f then
        btn.Text = "ERROR DE CARGA"
        warn(err)
        return
    end
    pcall(f)
    gui:Destroy()
end

local function iniciar()
    if SESSION then return true end
    local d = request({type = "init"})
    if not d then setEstado("SIN CONEXION CON EL SERVIDOR", VERMELHO); return false end
    if d.success ~= true then setEstado("ERROR DE APP: " .. tostring(d.message), VERMELHO); return false end
    SESSION = d.sessionid
    return true
end

local function autenticar(key, silencioso)
    if not iniciar() then return false end

    local data = request({type = "license", key = key, sessionid = SESSION, hwid = HWID})

    if data and data.success ~= true then
        local up = string.upper(key)
        if up ~= key then
            local reintento = request({type = "license", key = up, sessionid = SESSION, hwid = HWID})
            if reintento then
                data = reintento
                if reintento.success == true then key = up end
            end
        end
    end

    if not data then
        if not silencioso then setEstado("SIN CONEXION CON EL SERVIDOR", VERMELHO) end
        return false
    end

    if data.success ~= true then
        if not silencioso then setEstado("✖ " .. traducir(data.message), VERMELHO) end
        return false
    end

    local valido, dias, texto = checkSubs(data)
    if not valido then
        if not silencioso then setEstado("✖ KEY " .. texto, VERMELHO) end
        return false
    end

    CUENTA = { key = key, username = data.info and data.info.username }
    if writefile then pcall(writefile, KEYFILE, key) end
    return true, dias
end

-- canje / renovacion: true, dias, data, error, keyAGuardar
local function canjear(nueva)
    local d = request({type = "license", key = nueva, sessionid = SESSION, hwid = HWID})
    if d and d.success == true then
        local valido, dias, texto = checkSubs(d)
        if valido then return true, dias, d, nil, nueva end
        return false, nil, nil, "KEY " .. texto
    end

    if CUENTA and CUENTA.username then
        local up = request({type = "upgrade", key = nueva, sessionid = SESSION, username = CUENTA.username})
        if up and up.success == true then
            local re = request({type = "license", key = CUENTA.key, sessionid = SESSION, hwid = HWID})
            if re and re.success == true then
                local valido, dias = checkSubs(re)
                if valido then return true, dias, re, nil, CUENTA.key end
            end
            return true, nil, nil, nil, CUENTA.key
        end
        return false, nil, nil, traducir(up and up.message or "no se pudo canjear")
    end

    return false, nil, nil, traducir(d and d.message or "no se pudo canjear")
end

btn.MouseButton1Click:Connect(function()
    local key = (caja.Text or ""):gsub("%s", "")
    if key == "" then setEstado("PEGA UNA KEY", AMARILLO); return end

    btn.Text = "VERIFICANDO..."
    btn.Active = false

    local ok, dias = autenticar(key)
    if not ok then
        btn.Text = "VALIDAR Y EJECUTAR"
        btn.Active = true
        return
    end

    pintarContador(dias)
    setEstado("✔ ACCESO CONCEDIDO · " .. (dias and (dias .. " dias") or "sin vencimiento"), VERDE)
    btn.Text = "CARGANDO..."
    task.wait(0.6)
    ejecutar()
end)

btnRenovar.MouseButton1Click:Connect(function()
    local nueva = (caja.Text or ""):gsub("%s", "")
    if nueva == "" then setEstado("PEGA LA KEY NUEVA EN LA CAJA", AMARILLO); return end
    if not iniciar() then return end

    btnRenovar.Text = "CANJEANDO..."
    btnRenovar.Active = false

    local ok, dias, data, err, guardar = canjear(nueva)

    btnRenovar.Text = "CANJEAR / RENOVAR KEY"
    btnRenovar.Active = true

    if not ok then
        setEstado("✖ " .. tostring(err), VERMELHO)
        return
    end

    if data and data.info and data.info.username then
        CUENTA = { key = nueva, username = data.info.username }
    end
    if guardar and writefile then pcall(writefile, KEYFILE, guardar) end

    caja.Text = ""
    pintarContador(dias)
    setEstado("✔ KEY CANJEADA · " .. (dias and (dias .. " dias restantes") or "sin vencimiento"), VERDE)
end)

-- key guardada
task.spawn(function()
    if not (isfile and readfile) then return end
    local ok, guardada = pcall(function()
        if isfile(KEYFILE) then return readfile(KEYFILE) end
    end)
    if not ok or not guardada then return end

    local key = guardada:gsub("%s", "")
    if key == "" then return end

    btn.Text = "VERIFICANDO KEY GUARDADA..."
    local ok2, dias = autenticar(key, true)

    if ok2 then
        pintarContador(dias)
        setEstado("✔ KEY GUARDADA VALIDA · " .. (dias and (dias .. " dias") or "sin vencimiento"), VERDE)
        btn.Text = "CARGANDO..."
        task.wait(0.4)
        ejecutar()
    else
        btn.Text = "VALIDAR Y EJECUTAR"
        setEstado("Key guardada vencida o invalida. Pega una nueva.", AMARILLO)
    end
end)
