-- CEN | CKRP FNAF Night Assistant V3.2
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
local Window = Rayfield:CreateWindow({name='CEN | FNAF Night Assistant',subtitle='V3.2 | Central Kansas',sidebarLayout=true,theme='amethyst',configuration={autoSave=false,autoLoad=false,fileName='CEN_FNAF_V3'}})
local cfg = {turn=true,doors=true,lights=true,predict=true,saver=true,emergency=true,reopen=true,esp=true,through=true,labels=true,range=180,close=18,light=24,foxy=65,lead=2,low=20,hold=2}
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
        local l=Instance.new('TextLabel'); l.Size=UDim2.fromScale(1,1); l.BackgroundColor3=Color3.fromRGB(22,17,30); l.BackgroundTransparency=.25; l.TextColor3=specs[name].color; l.Font=Enum.Font.GothamMedium; l.TextSize=13; l.Parent=b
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
-- Automatic wall panel search from the office camera.
local RS=game:GetService('RunService')
local keys={'Ldoor','Llight','Rdoor','Rlight'}
local titles={Ldoor='Puerta izquierda',Rdoor='Puerta derecha',Llight='Luz izquierda',Rlight='Luz derecha'}
local pending={}

local function cast(cam,x,y)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=LP.Character and {LP.Character} or {}
    local r=cam:ViewportPointToRay(x,y)
    return Workspace:Raycast(r.Origin,r.Direction*45,params)
end
local function valid(c)
    return c and c.part:IsDescendantOf(Workspace)
end
local function delta(a,b)
    return math.max(math.abs(a.R-b.R),math.abs(a.G-b.G),math.abs(a.B-b.B))
end
local function readState(c,kind)
    if not valid(c) then return end
    local o=c.part
    c.direct=false
    local attrs=kind=='door' and {'Closed','IsClosed','DoorClosed'} or {'On','IsOn','LightOn'}
    for _,key in ipairs(attrs) do
        local a=o:GetAttribute(key); if type(a)=='boolean' then c.direct=true; return a end
        local v=o:FindFirstChild(key); if v and v:IsA('BoolValue') then c.direct=true; return v.Value end
    end
    local col=o.Color
    if kind=='door' then
        if col.G>.35 and col.G>col.R*1.6 and col.G>col.B*1.6 then return true end
        if col.R>.35 and col.R>col.G*1.6 and col.R>col.B*1.6 then return false end
    end
    if kind=='light' then
        local lamp=o:FindFirstChildWhichIsA('Light',true)
        if lamp then return lamp.Enabled end
        if col.R>.65 and col.G>.55 and col.B<.4 then return true end
        if not c.off then return end
        local diff=delta(col,c.off)
        if diff<.05 and o.Material==c.baseMaterial then return false end
        if c.baseMaterial~=Enum.Material.Neon and o.Material==Enum.Material.Neon then return true end
        if c.lit and delta(col,c.lit)<.05 and o.Material==c.litMaterial then return true end
        local request=pending[c.key]
        if request and request.desired and request.time~=math.huge and
            (diff>.075 or o.Material~=c.baseMaterial) then
            c.lit=col
            c.litMaterial=o.Material
            return true
        end
    end
end
local rightAxis,nextScan,panelInfo=nil,0,nil
local function neutral(col)
    local max=math.max(col.R,col.G,col.B)
    return max>=.38 and max-math.min(col.R,col.G,col.B)<.17
end
local function candidate(p)
    if p.Transparency>=.95 or (LP.Character and p:IsDescendantOf(LP.Character)) then return end
    local x,y,z=p.Size.X,p.Size.Y,p.Size.Z
    local w=math.max(x,z)
    if y<.12 or y>3 or w/y<.55 or w/y>1.7 or math.min(x,z)>w*1.1 then return end
    local rel=p.Position-office
    local side=rel:Dot(rightAxis)
    if math.abs(side)<.8 or math.abs(rel.Y)>6 or rel.Magnitude>22 then return end
    local n=norm(p.Name)
    local col=p.Color
    local isDoor=(col.G>.35 and col.G>math.max(col.R,col.B)*1.6) or (col.R>.35 and col.R>math.max(col.G,col.B)*1.6)
    local kind
    if n:find('light') or n:find('luz') then kind='light'
    elseif n:find('door') or n:find('puerta') or isDoor then kind='door'
    elseif neutral(col) or (col.R>.65 and col.G>.55 and col.B<.4) then kind='light' end
    if not kind then return end
    local named=n:find(kind) or n:find('button') or n:find('boton') or n:find('puerta') or n:find('luz')
    local score=(named and 3 or 0)+(p:FindFirstChildOfClass('ClickDetector') and 4 or 0)
    return {part=p,kind=kind,side=side<0 and 'L' or 'R',w=w,h=y,score=score,dist=rel.Magnitude}
end
local function pairScore(d,l)
    if d.side~=l.side then return end
    local gap=d.part.Position-l.part.Position
    local h=(d.h+l.h)*.5
    local ratio=gap.Y/h
    if ratio<.95 or ratio>3.4 or math.abs(d.h-l.h)>.4*h or math.abs(d.w-l.w)>.45*h then return end
    local offset=math.sqrt(gap.X^2+gap.Z^2)/h
    if offset>.45 then return end
    return d.score+l.score+ (d.part.Parent==l.part.Parent and 1 or 0)-offset*3-math.abs(ratio-1.6)-d.dist*.08
end
local function choose(doors,lights)
    local best,second={},{}
    for _,d in ipairs(doors) do
        for _,l in ipairs(lights) do
            local score=pairScore(d,l)
            local s=d.side
            if score then
                if not best[s] or score>best[s].score then
                    second[s]=best[s]; best[s]={door=d,light=l,score=score}
                elseif not second[s] or score>second[s].score then second[s]={score=score} end
            end
        end
    end
    for _,s in ipairs({'L','R'}) do
        if second[s] and best[s].score-second[s].score<.6 then best[s]=nil end
    end
    local a,b=best.L,best.R
    if not a or not b then return end
    local gap=a.door.part.Position-b.door.part.Position
    if math.abs(gap.Y)>1.5 or math.abs(gap:Dot(rightAxis))<gap.Magnitude*.7 then return end
    if math.abs(a.door.h-b.door.h)>.4*math.max(a.door.h,b.door.h) then return end
    return best
end
local function scan()
    nextScan=os.clock()+2
    if not office or not rightAxis then return end
    local doors,lights={},{}
    for _,p in ipairs(Workspace:GetPartBoundsInRadius(office,22)) do
        local c=candidate(p)
        if c then table.insert(c.kind=='door' and doors or lights,c) end
    end
    local pair=choose(doors,lights)
    if not pair then
        controls={}; setText(panelInfo,'Buscando dos paneles compatibles. Candidatos superiores: '..#doors..', inferiores: '..#lights)
        return
    end
    for _,key in ipairs(keys) do
        local kind=key:sub(2)
        local p=pair[key:sub(1,1)][kind].part
        if not controls[key] or controls[key].part~=p then
            local c={key=key,part=p,point=Vector3.new(0,0,0)}
            if kind=='light' and neutral(p.Color) then c.off=p.Color; c.baseMaterial=p.Material end
            controls[key]=c; pending[key]=nil
        end
    end
end
local function panelStatus()
    local found,known,estimated=0,0,0
    for _,key in ipairs(keys) do
        local c=controls[key]
        if valid(c) then
            found=found+1
            if readState(c,key:sub(2))~=nil then
                if not c.direct and c.off and not c.lit and not c.part:FindFirstChildWhichIsA('Light',true) then estimated=estimated+1
                else known=known+1 end
            end
        end
    end
    local msg=found..'/4 localizados | '..known..' legibles | '..estimated..' estimados'
    if found>0 then setText(panelInfo,msg) end
    return msg,found
end
local function project(cam,c)
    local p,inside=cam:WorldToViewportPoint(c.part.CFrame:PointToWorldSpace(c.point))
    if not inside or p.Z<=0 then return end
    local x,y=math.floor(p.X+.5),math.floor(p.Y+.5)
    local hit=cast(cam,x,y)
    if not hit or hit.Instance~=c.part then return end
    local inset=GuiService:GetGuiInset()
    for _,g in ipairs(PG:GetGuiObjectsAtPosition(x-inset.X,y-inset.Y)) do
        if (g:IsA('GuiButton') or g:IsA('TextBox')) and visible(g) then return end
    end
    return x,y
end
local function click(c,key,desired)
    local cam=Workspace.CurrentCamera
    if busy or not active or not alive or not cam or not valid(c) or os.clock()-lastInput<.18 then return false end
    if os.clock()<(c.retry or 0) then return false end
    busy=true
    local original,aimed
    local ok,result=pcall(function()
        local x,y=project(cam,c)
        if not x and cfg.turn then
            original=cam.CFrame
            aimed=CFrame.lookAt(original.Position,c.part.CFrame:PointToWorldSpace(c.point))
            cam.CFrame=aimed
            RS.RenderStepped:Wait()
            x,y=project(cam,c)
        end
        if not x then
            report(titles[key]..': gira hacia el panel y minimiza el menú.')
            c.retry=os.clock()+.8; return false
        end
        if not alive or not active or cam~=Workspace.CurrentCamera or readState(c,key:sub(2))~=(not desired) then return false end
        lastInput=os.clock()
        if UIS.TouchEnabled then
            VIM:SendTouchEvent(8824,0,x,y); task.wait(.04); VIM:SendTouchEvent(8824,2,x,y)
        else
            VIM:SendMouseButtonEvent(x,y,0,true,game,0); task.wait(.04); VIM:SendMouseButtonEvent(x,y,0,false,game,0)
        end
        return true
    end)
    if aimed and Workspace.CurrentCamera==cam and cam.CFrame.LookVector:Dot(aimed.LookVector)>.999 then cam.CFrame=original end
    busy=false
    if not ok then report('Entrada bloqueada: '..tostring(result)); c.retry=math.huge; return false end
    if result then actions=actions+1 end
    return result
end
local hud,paused,watchExit,finished=false,false,false,false
local misses,foundBefore=0,-1
local function discover()
    local exit=false

    power=nil; night=nil; local win=false
    for _,o in ipairs(PG:GetDescendants()) do
        if o:IsA('GuiObject') and visible(o) then
            local text=string.lower(readable(o)); local n=norm(o.Name)
            text=text:gsub('<[^>]+>','')
            local t=norm(text)
            if t=='salida' or t=='exit' or t=='levantarse' then exit=true end
            if text:find('power',1,true) or text:find('energia',1,true) or text:find('energía',1,true) or n=='power' or n=='powerlabel' then
                local v=tonumber(text:match('(%d+)%s*%%')); if v and v<=100 then power=v end
            end
            local v=tonumber(text:match('night%s*(%d+)') or text:match('noche%s*(%d+)')); if v and v>=1 and v<=6 then night=v end
            if text:match('^%s*6%s*:?%s*am%s*$') or text:match('^%s*6:00%s*am%s*$') then win=true end
        end
    end
    hud=exit and (night~=nil or power~=nil)
    if not exit then finished=false end
    if active and win then finished=true end
    if active and win and not sixAM then completed=completed+1; report('6 AM detectado; noche registrada.'); active=false end
    sixAM=win
end
local function ensure(key,desired,now)
    local o=controls[key]; if not o then return end
    local kind=key:sub(2); local state=readState(o,kind)
    local p=pending[key]
    if state==nil then
        if p and now-p.time>1.5 then p.time=math.huge end
        return
    end
    if p then
        if state==p.desired or desired~=p.desired then pending[key]=nil
        elseif p.time==math.huge or now-p.time<2 then return
        elseif kind=='door' and not p.retried then
            if click(o,key,desired) then
                p.time=os.clock(); p.retried=true
                report(titles[key]..' sin respuesta. Segundo intento enviado.')
            end
            return
        else report(key..': sin confirmacion; control pausado.'); pending[key]={desired=p.desired,time=math.huge}; return end
    end
    if state~=desired and click(o,key,desired) then pending[key]={desired=desired,time=os.clock()} end
end
local function stop() paused=true; active=false; controls={}; setText(panelInfo,'Detenido. Pulsa Buscar ahora para reanudar.'); for _,name in ipairs(names) do clearVisual(name) end; report('Asistente detenido; no cambia puertas al detenerse.') end
local function orient()
    local cam=Workspace.CurrentCamera
    if not cam then return false end
    local a=cam.CFrame.RightVector
    local axis=Vector3.new(a.X,0,a.Z)
    if axis.Magnitude<.1 then return false end
    rightAxis=axis.Unit
    office=cam.CFrame.Position
    return true
end
local function start()
    local camera=Workspace.CurrentCamera
    if not camera then notify('Camara no disponible.'); return end
    if busy then return end
    discover()
    if sixAM then notify('Espera a la siguiente noche.'); return end
    if not orient() then notify('Mira al escritorio.'); return end
    paused=false; watchExit=hud; misses=0
    controls={}
    office=camera.CFrame.Position; foxyAlert=false
    tracks={}; pending={}; lastThreat={L=0,R=0}; finished=false
    lastInput=os.clock()+4.82; active=true; scan()
    local msg,n=panelStatus(); foundBefore=n
    notify(msg..'. Minimiza el menú en 5 s.')
end
local function checkOffice()
    discover()
    if active then
        if hud then watchExit=true; misses=0
        elseif watchExit then
            misses=misses+1
            if misses>=3 then
                active=false; controls={}; tracks={}; office=nil
                setText(panelInfo,'Esperando la oficina.')
            end
        end
    elseif not paused then
        if sixAM or finished then setText(panelInfo,'Noche terminada.')
        elseif hud then start()
        else setText(panelInfo,'Esperando SALIDA y energía o noche. Si ya estás en la silla, pulsa Buscar ahora.') end
    end
end
local main=Window:CreateTab({name='Inicio'})
local panels=Window:CreateTab({name='Paneles'})
panelInfo=panels:CreateText({name='Detección automática',text='Esperando la oficina.'})
panels:CreateButton({name='Buscar ahora',callback=start})
panels:CreateButton({name='Detener',callback=stop})
panels:CreateText({name='Cómo funciona',text='Busca DOOR arriba y LIGHT debajo a ambos lados. Si hay dudas, vuelve a buscar sin pulsar botones.'})
local defense=Window:CreateTab({name='Defensa'})
local esp=Window:CreateTab({name='ESP'})
local monitoring=Window:CreateTab({name='Seguimiento'})
local util=Window:CreateTab({name='Diagnostico'})
local function toggle(tab,label,key) tab:CreateToggle({name=label,value=cfg[key],callback=function(v) cfg[key]=v end}) end
local function slider(tab,label,key,a,b) tab:CreateSlider({name=label,range={a,b},increment=1,value=cfg[key],callback=function(v) cfg[key]=v end}) end
main:CreateText({name='Antes de iniciar',text='Siéntate mirando al escritorio con las luces apagadas. La búsqueda comienza al detectar SALIDA y energía o noche.'})
main:CreateButton({name='Iniciar búsqueda automática',callback=start})
main:CreateButton({name='Detener',callback=stop})
status=main:CreateText({name='Estado en vivo',text='Detenido'})
toggle(panels,'Girar la cámara hacia el panel','turn')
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
util:CreateButton({name='Reescanear / desbloquear controles',callback=function() if not active then start(); return end; scan(); pending={}; for _,c in pairs(controls) do c.retry=nil end; discover(); notify('Controles desbloqueados') end})
local function cleanup()
    if not alive then return end
    alive=false; stop(); for _,c in ipairs(connections) do c:Disconnect() end
    if env.CEN_FNAF_STOP==cleanup then env.CEN_FNAF_STOP=nil end
    pcall(function() if not Window.unloaded then if Window.Unload then Window:Unload() else Window:Destroy() end end end)
end
env.CEN_FNAF_STOP=cleanup
util:CreateButton({name='Cerrar asistente',callback=cleanup})
local lastScan,lastUI=0,0
local function step()
    local now=os.clock()
    if now-lastScan>=.5 then lastScan=now; checkOffice() end
    if active and office then
        if now>=nextScan then
            for _,k in ipairs(keys) do if not valid(controls[k]) then if orient() then scan() end; break end end
        end
        local threats,near,known=sample(now)
        local f=tracks.Foxy
        local rushing=f and f.seen and f.danger and f.speed>4 and f.approach>1
        if rushing and not foxyAlert then notify('ALERTA: Foxy se acerca rapidamente.'); report('Foxy en aproximacion rapida.') end
        foxyAlert=rushing and true or false
        for _,s in ipairs({'L','R'}) do
            if threats[s] then
                lastThreat[s]=now
                if cfg.doors then ensure(s..'door',true,now) end
            end
        end
        for _,s in ipairs({'L','R'}) do
            if cfg.doors then
                if not threats[s] and cfg.reopen and known[s] and now-lastThreat[s]>=cfg.hold then ensure(s..'door',false,now) end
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
        local summary,n=panelStatus()
        if active and n~=foundBefore then foundBefore=n; notify(summary) end
        setText(status,summary..' | '..(active and 'ACTIVO' or 'DETENIDO')..' | Energia: '..(power and tostring(power)..'%' or 'no detectada')..' | Noche: '..tostring(night or '?'))
        setText(stats,string.format('Noches detectadas: %d/6\nGanancias registradas: $%.2f (manual)\nEntradas enviadas: %d',completed,money,actions))
        local d={}
        for _,k in ipairs(keys) do
            local c=controls[k]
            local kind=k:sub(2)
            local state=readState(c,kind)
            local text='buscando'
            if c and not valid(c) then text='buscando de nuevo'
            elseif c and state==nil then text='estado desconocido'
            elseif state~=nil then
                if kind=='door' then text=state and 'cerrada' or 'abierta'
                else text=state and 'encendida' or 'apagada' end
            end
            if c and kind=='light' and valid(c) then
                local col=c.part.Color
                text=text..string.format(' | RGB %.0f %.0f %.0f %s',col.R*255,col.G*255,col.B*255,tostring(c.part.Material):gsub('Enum.Material.',''))
                if not c.direct and c.off and not c.lit and not c.part:FindFirstChildWhichIsA('Light',true) and state~=nil then text=text..' (estimado)' end
            end
            if c and (c.retry==math.huge or (pending[k] and pending[k].time==math.huge)) then text=text..' (pausa)' end
            d[#d+1]=titles[k]..': '..text
        end
        setText(diag,table.concat(d,'\n')..'\n\n'..table.concat(log,'\n'))
    end
end
task.spawn(function() while alive do if Window.unloaded then cleanup(); break end; local ok,err=pcall(step); if not ok then report(err) end; task.wait(.12) end end)
notify('CEN | Inicio automático. Siéntate mirando al escritorio.')
