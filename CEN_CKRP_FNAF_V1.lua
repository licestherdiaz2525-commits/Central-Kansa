-- CEN | CKRP FNAF Night Assistant V1.0
-- Independent client assistant. CKRP's current interface has not been verified.
-- No guessed RemoteEvents, no currency edits. Auto input requires known button AND state.
local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local UIS = game:GetService('UserInputService')
local GuiService = game:GetService('GuiService')
local VIM = game:GetService('VirtualInputManager')
local LP = Players.LocalPlayer
local PG = LP:WaitForChild('PlayerGui')
local env = getgenv and getgenv() or _G
if type(env.CEN_FNAF_STOP) == 'function' then pcall(env.CEN_FNAF_STOP) end
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/gen2'))()
local Window = Rayfield:CreateWindow({name='CEN | FNAF Night Assistant',subtitle='V1.0 | Central Kansas',sidebarLayout=true,theme='amethyst',configuration={autoSave=false,autoLoad=false,fileName='CEN_FNAF_V1'}})
local cfg = {doors=true,lights=true,predict=true,saver=true,emergency=true,reopen=true,esp=true,through=true,labels=true,range=180,close=18,light=24,foxy=65,lead=2,low=20,hold=2}
local specs = {
    Freddy={color=Color3.fromRGB(185,132,75),side='R'},
    Bonnie={color=Color3.fromRGB(155,108,245),side='L'},
    Chica={color=Color3.fromRGB(255,213,65),side='R'},
    Foxy={color=Color3.fromRGB(255,82,82),side='L'}
}
local names = {'Freddy','Bonnie','Chica','Foxy'}
local tracks, visuals, candidates, connections = {},{}, {},{}
local controls, log = {},{}
local active, alive, busy = false,true,false
local office, power, night, sixAM = nil,nil,nil,false
local foxyAlert=false
local completed, money, actions = 0,0,0
local lastThreat={L=0,R=0}
local lastInput=0
local status, tracker, diag, stats
local function report(s)
    s=tostring(s)
    if log[1] ~= s then table.insert(log,1,s) end
    if #log>10 then table.remove(log) end
end
local function notify(s) pcall(function() Window:Notify({title='CEN | FNAF',content=s,duration=4}) end) end
local function setText(h,s) if h then pcall(function() h:Set(s) end) end end
local function norm(s) return string.lower(tostring(s or '')):gsub('[^%w]','') end
local function readable(o)
    if o:IsA('TextLabel') or o:IsA('TextButton') or o:IsA('TextBox') then return o.Text end
    return ''
end
local function visible(o)
    local p=o
    while p and p~=PG do
        if p:IsA('GuiObject') and not p.Visible then return false end
        if p:IsA('LayerCollector') and not p.Enabled then return false end
        p=p.Parent
    end
    return p==PG
end
local function who(o)
    local n=norm(o.Name)
    for _,name in ipairs(names) do
        local k=string.lower(name)
        if n==k or n==k..'model' or n==k..'animatronic' or n=='animatronic'..k then return name end
    end
end
local function partOf(o)
    if o:IsA('BasePart') then return o end
    if o:IsA('Model') then return o.PrimaryPart or o:FindFirstChild('HumanoidRootPart') or o:FindFirstChildWhichIsA('BasePart',true) end
end
local function add(o)
    if (o:IsA('Model') or o:IsA('BasePart')) and who(o) then candidates[o]=who(o) end
end
for _,o in ipairs(Workspace:GetDescendants()) do add(o) end
connections[#connections+1]=Workspace.DescendantAdded:Connect(add)
connections[#connections+1]=Workspace.DescendantRemoving:Connect(function(o) candidates[o]=nil end)
local function clearVisual(name)
    local v=visuals[name]
    if v then v.highlight:Destroy(); v.billboard:Destroy(); visuals[name]=nil end
end
local function draw(name,t)
    if not cfg.esp or not t or not t.part or not t.part.Parent then clearVisual(name); return end
    local v=visuals[name]
    if not v or v.obj~=t.obj then
        clearVisual(name)
        local h=Instance.new('Highlight'); h.Name='CEN_FNAF_Outline'; h.Adornee=t.obj; h.FillTransparency=.88; h.OutlineTransparency=.12; h.FillColor=specs[name].color; h.OutlineColor=specs[name].color; h.Parent=t.obj
        local b=Instance.new('BillboardGui'); b.Name='CEN_FNAF_Label'; b.Adornee=t.part; b.Size=UDim2.fromOffset(190,48); b.StudsOffset=Vector3.new(0,3.6,0); b.MaxDistance=cfg.range; b.Parent=PG
        local l=Instance.new('TextLabel'); l.Size=UDim2.fromScale(1,1); l.BackgroundColor3=Color3.fromRGB(22,17,30); l.BackgroundTransparency=.25; l.TextColor3=specs[name].color; l.Font=Enum.Font.GothamSemibold; l.TextSize=13; l.Parent=b
        local c=Instance.new('UICorner'); c.CornerRadius=UDim.new(0,8); c.Parent=l
        v={obj=t.obj,highlight=h,billboard=b,label=l}; visuals[name]=v
    end
    v.highlight.DepthMode=cfg.through and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    v.billboard.AlwaysOnTop=cfg.through; v.billboard.Enabled=cfg.labels; v.billboard.MaxDistance=cfg.range
    v.label.Text=string.format('%s | %.0f studs\n%s | %.1f studs/s',name,t.distance,t.danger and 'PELIGRO' or (t.speed>1 and 'MOVIMIENTO' or 'Quieto'),t.speed)
end
local function sample(now)
    local nearest={}
    for o,name in pairs(candidates) do
        if o.Parent then
            local p=partOf(o)
            if p and p:IsA('BasePart') then
                local d=(p.Position-office).Magnitude
                if d<=cfg.range and (not nearest[name] or d<nearest[name].d) then nearest[name]={obj=o,part=p,d=d} end
            end
        end
    end
    local threat={L=false,R=false}; local close={L=false,R=false}; local known={L=true,R=true}
    for _,name in ipairs(names) do
        local old=tracks[name]; local n=nearest[name]; local side=specs[name].side
        if n then
            local p=n.part.Position; local speed,approach=0,0
            if old and old.obj==n.obj and old.seen and now>old.time then
                local dt=now-old.time; speed=(p-old.pos).Magnitude/dt; approach=(old.distance-n.d)/dt
            end
            local eta=approach>0.5 and n.d/approach or math.huge
            local danger=n.d<=cfg.close or (cfg.predict and approach>1 and eta<=cfg.lead)
            if name=='Foxy' and cfg.predict and n.d<=cfg.foxy and speed>4 and approach>1 then danger=true end
            local t={obj=n.obj,part=n.part,pos=p,distance=n.d,speed=speed,approach=approach,time=now,seen=true,danger=danger,eta=eta}
            tracks[name]=t
            if danger then threat[side]=true end
            if n.d<=cfg.light then close[side]=true end
            draw(name,t)
        else
            known[side]=false
            if old then old.seen=false end
            clearVisual(name)
        end
    end
    return threat,close,known
end
-- UI discovery: only explicit left/right and door/light identifiers. Never guess a remote.
local function identify(o)
    local n=norm(o.Name..' '..readable(o)); local p=o.Parent
    if p and p~=PG then n=n..norm(p.Name) end
    local side=(n:find('left',1,true) or n:find('izquierda',1,true)) and 'L' or ((n:find('right',1,true) or n:find('derecha',1,true)) and 'R' or nil)
    local kind=(n:find('door',1,true) or n:find('puerta',1,true)) and 'door' or ((n:find('light',1,true) or n:find('luz',1,true)) and 'light' or nil)
    if side and kind then return side..kind end
end
local function readState(o,kind)
    local attrs=kind=='door' and {'Closed','IsClosed','DoorClosed'} or {'On','IsOn','LightOn','Enabled'}
    for _,key in ipairs(attrs) do
        local a=o:GetAttribute(key); if type(a)=='boolean' then return a end
        local v=o:FindFirstChild(key); if v and v:IsA('BoolValue') then return v.Value end
    end
    local text=string.lower(readable(o))
    -- Explicit current status only; action labels ("close door") are not states.
    if kind=='door' then
        if text:find('closed',1,true) or text:find('cerrada',1,true) then return true end
        if text:find('door: open',1,true)  or text:find('puerta abierta',1,true) then return false end
    else
        if text:find('light: on',1,true)  or text:find('luz encendida',1,true) then return true end
        if text:find('light: off',1,true)  or text:find('luz apagada',1,true) then return false end
    end
end
local function discover()
    local found,ambiguous={},{}
    power=nil; night=nil; local win=false
    for _,o in ipairs(PG:GetDescendants()) do
        if o:IsA('GuiObject') and visible(o) then
            local text=string.lower(readable(o)); local n=norm(o.Name)
            if o:IsA('GuiButton') then
                local key=identify(o)
                if key then if found[key] and found[key]~=o then ambiguous[key]=true else found[key]=o end end
            end
            if text:find('power',1,true) or text:find('energia',1,true) or text:find('energía',1,true) or n=='power' or n=='powerlabel' then
                local v=tonumber(text:match('(%d+)%s*%%')); if v and v<=100 then power=v end
            end
            local v=tonumber(text:match('night%s*(%d+)') or text:match('noche%s*(%d+)')); if v and v>=1 and v<=6 then night=v end
            if text:match('^%s*6%s*:?%s*am%s*$') or text:match('^%s*6:00%s*am%s*$') then win=true end
        end
    end
    for k in pairs(ambiguous) do found[k]=nil end
    controls=found
    if active and win and not sixAM then completed=completed+1; report('6 AM detectado; noche registrada.'); active=false end
    sixAM=win
end
local function click(o)
    if not active or not alive or not o or not visible(o) or busy then return false end
    if os.clock()-lastInput<.20 then return false end
    local size,pos=o.AbsoluteSize,o.AbsolutePosition
    if size.X<3 or size.Y<3 then return false end
    local root=o:FindFirstAncestorWhichIsA('ScreenGui')
    local inset=GuiService:GetGuiInset()
    if root and root.IgnoreGuiInset then inset=Vector2.new(0,0) end
    local x,y=pos.X+size.X/2+inset.X,pos.Y+size.Y/2+inset.Y
    busy=true; lastInput=os.clock()
    local ok,err=pcall(function()
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            VIM:SendTouchEvent(8824,0,x,y); task.wait(.03); VIM:SendTouchEvent(8824,2,x,y)
        else
            VIM:SendMouseButtonEvent(x,y,0,true,game,0); task.wait(.03); VIM:SendMouseButtonEvent(x,y,0,false,game,0)
        end
    end)
    busy=false
    if ok then actions=actions+1 else report('Input: '..tostring(err)) end
    return ok
end
local pending={}
local function ensure(key,desired,now)
    local o=controls[key]; if not o then return end
    local kind=key:sub(2); local state=readState(o,kind)
    if state==nil then return end
    local p=pending[key]
    if p then
        if state==p.desired then pending[key]=nil
        elseif p.time==math.huge or now-p.time<1.5 then return
        else report(key..': sin confirmacion; control pausado.'); pending[key]={desired=p.desired,time=math.huge}; return end
    end
    if state~=desired and click(o) then pending[key]={desired=desired,time=now} end
end
local function stop() active=false; for _,name in ipairs(names) do clearVisual(name) end; report('Asistente detenido; no cambia puertas al detenerse.') end
local function start()
    local camera=Workspace.CurrentCamera
    if not camera then notify('Camara no disponible.'); return end
    office=camera.CFrame.Position; foxyAlert=false
    tracks={}; pending={}; lastThreat={L=0,R=0}; sixAM=false; active=false; discover()
    active=true; notify('Iniciado. Oficina fijada; revisa Diagnostico.')
end
local main=Window:CreateTab({name='Inicio'})
local defense=Window:CreateTab({name='Defensa'})
local esp=Window:CreateTab({name='ESP'})
local monitoring=Window:CreateTab({name='Seguimiento'})
local util=Window:CreateTab({name='Diagnostico'})
local function toggle(tab,label,key) tab:CreateToggle({name=label,value=cfg[key],callback=function(v) cfg[key]=v end}) end
local function slider(tab,label,key,a,b) tab:CreateSlider({name=label,range={a,b},increment=1,value=cfg[key],callback=function(v) cfg[key]=v end}) end
main:CreateText({name='Antes de iniciar',text='Entra a la oficina y mira al frente. Iniciar fija su posicion. El reconocimiento de la interfaz de CKRP no esta confirmado.'})
main:CreateButton({name='Iniciar / recalibrar oficina',callback=start})
main:CreateButton({name='Detener',callback=stop})
status=main:CreateText({name='Estado en vivo',text='Detenido'})
toggle(defense,'Auto Door','doors'); toggle(defense,'Auto Light','lights'); toggle(defense,'Predictive Defense','predict'); toggle(defense,'Power Saver','saver'); toggle(defense,'Emergency Mode','emergency'); toggle(defense,'Auto Reopen','reopen')
slider(defense,'Distancia de cierre (studs)','close',5,50); slider(defense,'Alcance de Foxy (studs)','foxy',20,150); slider(defense,'Anticipacion (segundos)','lead',1,6); slider(defense,'Rango de luces (studs)','light',5,50); slider(defense,'Energia baja (%)','low',5,50); slider(defense,'Espera para abrir (s)','hold',1,10)
toggle(esp,'ESP Animatronicos','esp'); toggle(esp,'Ver a traves de paredes','through'); toggle(esp,'Nombre / distancia / velocidad','labels'); slider(esp,'Distancia de deteccion','range',50,500)
tracker=monitoring:CreateText({name='Movement Tracker',text='Sin datos'})
local function flipSide(name) specs[name].side=specs[name].side=='L' and 'R' or 'L'; notify(name..': '..specs[name].side) end
for _,name in ipairs(names) do local n=name; monitoring:CreateButton({name='Invertir lado de '..n,callback=function() flipSide(n) end}) end
stats=monitoring:CreateText({name='Night Tracker',text='0 noches'})
monitoring:CreateInput({name='Registrar ganancias confirmadas ($)',numeric=true,value='0',callback=function(v) money=tonumber(v) or money end})
monitoring:CreateButton({name='Reiniciar estadisticas',callback=function() completed=0; money=0; actions=0 end})
diag=util:CreateText({name='Controles detectados',text='Inicia en la oficina'})
util:CreateButton({name='Reescanear / desbloquear controles',callback=function() pending={}; discover(); notify('Escaneo completado') end})
local function cleanup()
    if not alive then return end
    alive=false; stop(); for _,c in ipairs(connections) do c:Disconnect() end
    if env.CEN_FNAF_STOP==cleanup then env.CEN_FNAF_STOP=nil end
    pcall(function() Window:Destroy() end)
end
env.CEN_FNAF_STOP=cleanup
util:CreateButton({name='Cerrar asistente',callback=cleanup})
local lastScan,lastUI=0,0
local function step()
    local now=os.clock()
    if now-lastScan>=.5 then lastScan=now; discover() end
    if active and office then
        local threats,near,known=sample(now)
        local f=tracks.Foxy
        local rushing=f and f.seen and f.danger and f.speed>4 and f.approach>1
        if rushing and not foxyAlert then notify('ALERTA: Foxy se acerca rapidamente.'); report('Foxy en aproximacion rapida.') end
        foxyAlert=rushing and true or false
        for _,s in ipairs({'L','R'}) do
            if threats[s] then lastThreat[s]=now end
            if cfg.doors then
                if threats[s] then ensure(s..'door',true,now)
                elseif cfg.reopen and known[s] and now-lastThreat[s]>=cfg.hold then ensure(s..'door',false,now) end
            end
            if cfg.lights then
                local conserve=cfg.saver and (power==nil or power<=cfg.low)
                local want=near[s] and not conserve and not threats[s]
                if cfg.emergency and threats.L and threats.R then want=false end
                ensure(s..'light',want,now)
            end
        end
    else for _,name in ipairs(names) do clearVisual(name) end end
    if now-lastUI>=.5 then
        lastUI=now
        local rows={}; for _,name in ipairs(names) do local t=tracks[name]; rows[#rows+1]=name..' ('..specs[name].side..'): '..(t and t.seen and string.format('%.0f studs | %.1f studs/s | %s | %s',t.distance,t.speed,t.approach>1 and 'acercandose' or (t.approach< -1 and 'alejandose' or 'estable'),t.danger and 'PELIGRO' or 'vigilando') or (t and string.format('ultima vez %.0f studs; sin señal',t.distance) or 'no detectado')) end
        setText(tracker,table.concat(rows,'\n'))
        setText(status,(active and 'ACTIVO' or 'DETENIDO')..' | Energia: '..(power and tostring(power)..'%' or 'no detectada')..' | Noche: '..tostring(night or '?'))
        setText(stats,string.format('Noches detectadas: %d/6\nGanancias registradas: $%.2f (manual)\nEntradas enviadas: %d',completed,money,actions))
        local d={}; for _,k in ipairs({'Ldoor','Rdoor','Llight','Rlight'}) do local o=controls[k]; local state=o and readState(o,k:sub(2)); d[#d+1]=k..': '..(o and (o:GetFullName()..' | '..(state==nil and 'estado desconocido' or tostring(state))) or 'no reconocido') end
        setText(diag,table.concat(d,'\n')..'\n\n'..table.concat(log,'\n'))
    end
end
task.spawn(function() while alive do local ok,err=pcall(step); if not ok then report(err) end; task.wait(.12) end end)
notify('Creado por CEN | Inicia desde la oficina.')
