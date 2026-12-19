-- CEN | CKRP Job Assistant V1.1 | Rayfield Gen 2
-- Standalone client UI. Experimental matching of visible delivery prompts.
-- Does not call guessed RemoteEvents. Server controls actual rewards and acceptance.
local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local player = Players.LocalPlayer
local pg = player:WaitForChild('PlayerGui')
local env = (type(getgenv) == 'function' and getgenv()) or _G
if type(env.CEN_CKRP_Stop) == 'function' then pcall(env.CEN_CKRP_Stop) end
local old = pg:FindFirstChild('CEN_CKRP_Assistant')
if old then old:Destroy() end

local jobs = {'WConalds', 'Ciudad de las hamburguesas', 'Corredor de carretera', 'Via rapida', 'Capitan del dolar', 'Companeros del motor', 'Pizza de Lattanzi', 'Caverna de pizza'}
local pickWords = {'pick up order','pickup order','collect order','take order','pick up food','collect food','pick up pizza','collect pizza','recoger pedido','recoger orden','recoger comida','recoger pizza','retirar pedido','tomar pedido'}
local dropWords = {'deliver order','deliver food','deliver pizza','drop off order','dropoff order','drop off food','drop off pizza','hand over order','give order','entregar pedido','entregar orden','entregar comida','entregar pizza'}
local carriedWords = {'delivery order','food order','pizza order','delivery bag','pedido de entrega','bolsa de entrega','pedido de comida','pedido de pizza'}
local jobIndex, count, running, alive = 1, 0, false, true
local teleport, state, started, generation = true, 'pickup', 0, 0
local elapsed = 0
local lastIssue = ''
local function norm(s)
    s = string.lower(tostring(s or ''))
    s = s:gsub('á','a'):gsub('é','e'):gsub('í','i'):gsub('ó','o'):gsub('ú','u')
    return s:gsub('[%p%c]',' '):gsub('%s+',' ')
end
local function contains(text, words)
    for _, word in ipairs(words) do if text:find(word,1,true) then return true end end
    return false
end
local function root()
    return player.Character and player.Character:FindFirstChild('HumanoidRootPart')
end
local function position(prompt)
    local p = prompt.Parent
    if not p then return nil end
    if p:IsA('Attachment') then return p.WorldPosition end
    if p:IsA('BasePart') then return p.Position end
    if p:IsA('Model') then return p:GetPivot().Position end
    return nil
end
local function hasOrder()
    for _, container in ipairs({player.Character or pg, player:FindFirstChildOfClass('Backpack') or pg}) do
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA('Tool') and contains(norm(child.Name),carriedWords) then return true end
        end
    end
    return false
end
local function promptKind(p)
    local s = norm(p.ActionText .. ' ' .. p.ObjectText)
    if contains(s,dropWords) then return 'delivery' end
    if contains(s,pickWords) then return 'pickup' end
    return nil
end
local function scan(kind)
    local out = {}
    local r = root()
    if not r then return out end
    for _, p in ipairs(Workspace:GetDescendants()) do
        if p:IsA('ProximityPrompt') and p.Enabled and promptKind(p) == kind then
            local pos = position(p)
            if pos then table.insert(out,{prompt=p,pos=pos,distance=(pos-r.Position).Magnitude}) end
        end
    end
    table.sort(out,function(a,b) return a.distance<b.distance end)
    return out
end

-- Rayfield Gen 2: stable distribution; no legacy Rayfield or local key.
local ok, Rayfield = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
end)
if not ok or not Rayfield then
    warn("[CEN CKRP] No se pudo cargar Rayfield Gen 2: " .. tostring(Rayfield))
    return
end
local Window = Rayfield:CreateWindow({
    name = "CEN | CKRP Job Assistant",
    subtitle = "V1.1 | Creado por CEN",
    sidebarLayout = true,
    theme = "amethyst",
    configuration = {autoSave = false, fileName = "CEN_CKRP_Gen2"}
})
if not Window then return warn("[CEN CKRP] No se pudo crear la ventana.") end
local Jobs = Window:CreateTab({name = "Trabajos", icon = "briefcase"})
local Delivery = Window:CreateTab({name = "Entregas", icon = "package"})
local Stats = Window:CreateTab({name = "Estadisticas", icon = "chart-bar"})
local Settings = Window:CreateTab({name = "Ajustes", icon = "settings"})
Jobs:CreateSection({name = "Empleo"})
local jobInfo = Jobs:CreateText({name = "Trabajo seleccionado", text = jobs[jobIndex]})
Jobs:CreateText({name = "Disponibilidad", text = "WConalds y las dos pizzerias: deteccion experimental. Los otros cinco trabajos: registro manual. Selecciona el empleo real en el juego."})
Delivery:CreateSection({name = "Control de entregas"})
local status = Delivery:CreateText({name = "Estado", text = "Selecciona tu empleo dentro del juego."})
Stats:CreateSection({name = "Sesion"})
local stats = Stats:CreateText({name = "Contador y tiempo", text = "Ciclos detectados: 0 | 00:00"})
local errors = Stats:CreateText({name = "Ultimo error", text = "Ninguno registrado."})
local function setStatus(message)
    if alive and not Window.unloaded then status:Set(message) end
end
local function sessionSeconds()
    return elapsed + (running and math.max(0, os.time() - started) or 0)
end
local function stop(msg)
    if running then elapsed = sessionSeconds() end
    running = false
    generation = generation + 1
    setStatus(msg or "Detenido.")
end
local jobDropdown
jobDropdown = Jobs:CreateDropdown({
    name = "Seleccionar trabajo", options = jobs, value = jobs[jobIndex], multiSelect = false,
    callback = function(value)
        if running then
            if jobDropdown then jobDropdown:Set(jobs[jobIndex], true) end
            setStatus("Deten el ciclo antes de cambiar de trabajo.")
            return
        end
        local selected = type(value) == "table" and value[1] or value
        for index, name in ipairs(jobs) do
            if selected == name then jobIndex = index; jobInfo:Set(name); break end
        end
    end
})
local tpToggle
tpToggle = Delivery:CreateToggle({name = "Teleport", value = teleport, forgetState = true,
    description = "Opcion original de V1.0. No garantiza que el servidor acepte la accion.",
    callback = function(v)
        if running then
            if tpToggle then tpToggle:Set(teleport, true) end
            setStatus("Deten el ciclo antes de cambiar Teleport.")
            return
        end
        teleport = v == true
    end
})
Delivery:CreateButton({name = "Iniciar", callback = function()
    if running or not alive then return end
    if jobIndex ~= 1 and jobIndex ~= 7 and jobIndex ~= 8 then
        setStatus("Este empleo solo tiene registro manual."); return
    end
    if type(fireproximityprompt) ~= "function" then
        setStatus("No hay activacion de prompts disponible en este entorno."); return
    end
    state = hasOrder() and "delivery" or "pickup"
    running = true; generation = generation + 1; started = os.time()
    setStatus("Buscando " .. state .. "...")
end})
Delivery:CreateButton({name = "Detener", callback = function() stop() end})
Stats:CreateButton({name = "Registrar entrega manual", callback = function()
    if running then setStatus("Deten el ciclo antes de registrar manualmente."); return end
    count = count + 1
    setStatus("Entrega registrada manualmente.")
end})
Stats:CreateButton({name = "Reiniciar estadisticas", callback = function()
    if running then setStatus("Deten el ciclo antes de reiniciar."); return end
    count, elapsed, started = 0, 0, 0
    lastIssue = ""; errors:Set("Ninguno registrado.")
    stats:Set("Ciclos detectados: 0 | 00:00")
end})
Settings:CreateText({name = "Informacion", text = "Creado por CEN | V1.1. El contador no confirma pagos. Las acciones dependen de las reglas y la validacion del servidor."})
local function shutdown()
    if not alive then return end
    alive = false; running = false; generation = generation + 1
    if env.CEN_CKRP_Stop == shutdown then env.CEN_CKRP_Stop = nil end
    if not Window.unloaded then pcall(function() Window:Unload() end) end
end
env.CEN_CKRP_Stop = shutdown
Settings:CreateButton({name = "Cerrar completamente", callback = shutdown})
Window:Notify({title = "CEN | CKRP V1.1", content = "Creado por CEN. Interfaz Gen 2 cargada.", duration = 5})
local function active(g) return alive and not Window.unloaded and running and generation == g end
local function step(g)
    local r = root()
    if not r then setStatus('Esperando personaje...'); return end
    local options = scan(state)
    if #options == 0 then
        setStatus(state == 'pickup' and 'Sin prompt de recogida reconocido.' or 'Sin prompt de entrega reconocido.')
        return
    end
    if #options > 1 then
        setStatus('Varios objetivos detectados. Acercate al correcto.')
        if options[1].distance > 12 or options[2].distance - options[1].distance < 8 then return end
    end
    local item = options[1]
    local p = item.prompt
    local before = hasOrder()
    if item.distance > math.max(2,p.MaxActivationDistance-1) then
        if not teleport then setStatus(string.format('Objetivo a %.0f studs. Acercate.',item.distance)); return end
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass('Humanoid')
        if hum and hum.SeatPart then stop('Sal del vehiculo antes de usar teleport.'); return end
        if not active(g) then return end
        char:PivotTo(CFrame.new(item.pos + Vector3.new(0,3,0)))
        task.wait(0.6)
    end
    if not active(g) then return end
    r = root()
    if not r or not p:IsDescendantOf(Workspace) or not p.Enabled then return end
    local pos = position(p)
    if not pos or (r.Position-pos).Magnitude > p.MaxActivationDistance + 1 then
        stop('El objetivo no esta dentro del alcance.'); return
    end
    setStatus(state == 'pickup' and 'Intentando recoger...' or 'Intentando entregar...')
    local ok, err = pcall(function() fireproximityprompt(p) end)
    if not ok then stop('Error de activacion: '..tostring(err)); return end
    -- Require a recognizable inventory transition or a new opposite prompt.
    -- Neither is proof of payment; this counts observed cycles only.
    local nextState = state == 'pickup' and 'delivery' or 'pickup'
    local confirmed = false
    for i=1,10 do
        task.wait(0.4)
        if not active(g) then return end
        local now = hasOrder()
        if (state == 'pickup' and not before and now) or (state == 'delivery' and before and not now) then
            confirmed = true; break
        end
        if p:IsDescendantOf(Workspace) and not p.Enabled and #scan(nextState) == 1 then
            confirmed = true; break
        end
    end
    if not confirmed then stop('Accion sin confirmacion. Revisa el pedido en el juego.'); return end
    if state == 'delivery' then count = count + 1 end
    state = nextState
    setStatus(state == 'pickup' and 'Buscando siguiente pedido...' or 'Buscando destino de entrega...')
end

task.spawn(function()
    while alive do
        if Window.unloaded then shutdown(); break end
        if running then
            local ok, err = pcall(step,generation)
            if not ok and alive and not Window.unloaded then lastIssue=tostring(err); errors:Set(lastIssue); stop('Error: '..lastIssue) end
        end
        task.wait(1.2)
    end
end)
task.spawn(function()
    while alive do
        if Window.unloaded then shutdown(); break end
        local seconds = sessionSeconds()
        stats:Set(string.format('Ciclos detectados: %d | %02d:%02d',count,math.floor(seconds/60),seconds%60))
        task.wait(1)
    end
end)
