-- CEN | CKRP | Solo indicadores visuales
local P=game:GetService("Players")
local W=workspace
local R=game:GetService("RunService")
local me=P.LocalPlayer
local pg=me:WaitForChild("PlayerGui")
local env=getgenv and getgenv() or _G
if type(env.CEN_FNAF_STOP)=="function" then pcall(env.CEN_FNAF_STOP) end
local rgb=Color3.fromRGB
local names={"Freddy","Bonnie","Chica","Foxy"}
local colors={Freddy=rgb(255,159,74),Bonnie=rgb(187,139,255),Chica=rgb(255,234,79),Foxy=rgb(255,74,91)}
local cfg={enabled=true,labels=true,size=100,range=500,fill=40}
local function identify(raw)
    local s=raw:lower():gsub("[^%w]","")
    for _,n in ipairs(names) do
        local k=n:lower()
        local pre,post=s:match("^(.-)"..k.."(.*)$")
        if pre then
            local function allowed(a)
                return a:gsub("animatronic",""):gsub("model",""):gsub("npc",""):gsub("rig",""):gsub("fnaf",""):gsub("ai",""):gsub("enemy",""):gsub("%d","")==""
            end
            if allowed(pre) and allowed(post) then return n end
        end
    end
end
local function make(t,parent,props)
    local o=Instance.new(t)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local gui=make("ScreenGui",pg,{Name="CEN_Animatronics",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=12})
local pool,marks,links={},{},{}
local alive=true
local window,status
local function bind(sig,fn) links[#links+1]=sig:Connect(fn) end
local function add(o)
    if o:IsA("Model") or o:IsA("BasePart") then
        local n=identify(o.Name)
        if n then pool[o]=n end
    end
end
local function target(o)
    local a=o
    while a and a~=W do
        if a:IsA("Model") and P:GetPlayerFromCharacter(a) then return end
        if a~=o and pool[a] then return end
        a=a.Parent
    end
    if o:IsA("BasePart") then return o end
    local p=o:FindFirstChild("HumanoidRootPart") or o.PrimaryPart or o:FindFirstChild("Head",true)
    if p and p:IsA("BasePart") then return p end
    return o:FindFirstChildWhichIsA("BasePart",true)
end
local function remove(n)
    local m=marks[n]
    if m then m.h:Destroy(); m.box:Destroy(); marks[n]=nil end
end
local function create(n,o)
    local c=colors[n]
    local h=make("Highlight",o,{Name="CEN_Outline",Adornee=o,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,FillColor=c,OutlineColor=c,OutlineTransparency=0})
    local box=make("Frame",gui,{Size=UDim2.fromOffset(156,48),BackgroundColor3=rgb(12,12,21),BackgroundTransparency=.06,BorderSizePixel=0,Visible=false})
    make("UICorner",box,{CornerRadius=UDim.new(0,9)})
    make("UIStroke",box,{Color=c,Thickness=2})
    local scale=make("UIScale",box,{})
    local function row(y,height,font,size,color)
        return make("TextLabel",box,{BackgroundTransparency=1,Position=UDim2.fromOffset(0,y),Size=UDim2.fromOffset(156,height),Font=font,TextSize=size,TextColor3=color,Text=""})
    end
    local m={o=o,h=h,box=box,scale=scale,title=row(1,24,Enum.Font.GothamBold,18,c),detail=row(24,21,Enum.Font.GothamBold,13,rgb(255,255,255))}
    marks[n]=m
    return m
end
local last=""
local function sample(now,origin)
    local nearest={}
    if cfg.enabled then
        for o,n in pairs(pool) do
            if o.Parent then
                local p=target(o)
                if p then
                    local d=(p.Position-origin).Magnitude
                    if d<=cfg.range and (not nearest[n] or nearest[n].d>d) then nearest[n]={o=o,p=p,d=d} end
                end
            end
        end
    end
    local found={}
    for _,n in ipairs(names) do
        local t=nearest[n]
        local m=marks[n]
        if not t then remove(n)
        else
            found[#found+1]=n
            if not m or m.o~=t.o then remove(n); m=create(n,t.o) end
            local pos=t.p.Position
            local state="Quieto"
            if m.pos and m.p==t.p and now>m.time then
                local step=pos-m.pos
                local dt=now-m.time
                if step.Magnitude>.6*dt then
                    local approach=((m.pos-origin).Magnitude-t.d)/dt
                    state=approach>1 and "Se acerca" or (approach< -1 and "Se aleja" or "En marcha")
                end
            end
            m.pos,m.time,m.p=pos,now,t.p
            m.h.FillTransparency=1-cfg.fill/100
            m.detail.Text=string.format("%.0f st  ·  %s",t.d,state)
        end
    end
    local s=cfg.enabled and (#found.."/4  "..table.concat(found,"  ")) or "Desactivado"
    if status and s~=last then last=s; pcall(function() status:Set(s) end) end
end
local function place(x,y,w,h,X,Y,used)
    x=math.clamp(x,6,X-w-6)
    for _,i in ipairs({0,-1,1,-2,2,-3,3}) do
        local b=math.clamp(y+i*(h+6),8,Y-h-8)
        local free=true
        for _,u in ipairs(used) do
            if math.abs(x-u.x)<w+4 and math.abs(b-u.y)<h+4 then free=false; break end
        end
        if free then used[#used+1]={x=x,y=b}; return x,b end
    end
end
local function draw(cam)
    local X,Y=cam.ViewportSize.X,cam.ViewportSize.Y
    if X<200 or Y<120 then return end
    local scale=math.min(cfg.size/100,(Y-38)/192,(X-14)/156)
    local w,h=156*scale,48*scale
    local used={}
    for _,n in ipairs(names) do
        local m=marks[n]
        if m then
            local visible=cfg.enabled and cfg.labels and m.p.Parent~=nil
            if visible then
                local v,on=cam:WorldToViewportPoint(m.p.Position+Vector3.new(0,3.4,0))
                local x,y=v.X-w/2,v.Y-h
                local title=n
                if not on or v.Z<=0 then
                    local p=cam.CFrame:PointToObjectSpace(m.p.Position)
                    local left=p.X<0
                    x=left and 6 or X-w-6
                    y=(Y-h)/2
                    title=(left and "< " or "")..n..(p.Z>0 and " atrás" or "")..(left and "" or " >")
                end
                local a,b=place(x,y,w,h,X,Y,used)
                visible=a~=nil
                if visible then
                    m.title.Text=title
                    m.scale.Scale=scale
                    m.box.Position=UDim2.fromOffset(a,b)
                end
            end
            m.box.Visible=visible
        end
    end
end
local function stop()
    if not alive then return end
    alive=false
    for _,c in ipairs(links) do c:Disconnect() end
    for _,n in ipairs(names) do remove(n) end
    gui:Destroy()
    if env.CEN_FNAF_STOP==stop then env.CEN_FNAF_STOP=nil end
    if window and not window.unloaded then pcall(function() window:Unload() end) end
end
env.CEN_FNAF_STOP=stop
bind(W.DescendantAdded,add)
bind(W.DescendantRemoving,function(o) pool[o]=nil end)
for _,o in ipairs(W:GetDescendants()) do add(o) end
local nextUpdate=0
bind(R.RenderStepped,function()
    if window and window.unloaded then stop(); return end
    local cam=W.CurrentCamera
    if not cam then return end
    local now=os.clock()
    if now>=nextUpdate then
        nextUpdate=now+.12
        local root=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
        sample(now,root and root.Position or cam.CFrame.Position)
    end
    draw(cam)
end)
local ok,err=pcall(function()
    local ui=loadstring(game:HttpGet("https://sirius.menu/gen2"))()
    if not alive then return end
    window=ui:CreateWindow({name="CEN | Animatrónicos",subtitle="Solo ESP",sidebarLayout=true,theme="amethyst",configuration={autoSave=false,autoLoad=false,fileName="CEN_ESP"}})
    local tab=window:CreateTab({name="ESP"})
    tab:CreateButton({name="Cerrar ESP",callback=stop})
    status=tab:CreateText({name="En alcance",text="Buscando..."})
    tab:CreateToggle({name="Activar ESP",value=true,callback=function(v) cfg.enabled=v end})
    tab:CreateToggle({name="Mostrar etiquetas",value=true,callback=function(v) cfg.labels=v end})
    local function slider(label,key,a,b)
        tab:CreateSlider({name=label,value=cfg[key],range={a,b},increment=5,callback=function(v) cfg[key]=v end})
    end
    slider("Tamaño (%)","size",75,150)
    slider("Intensidad del relleno (%)","fill",0,90)
    slider("Alcance (studs)","range",50,1000)
end)
if not ok and alive then
    warn(tostring(err))
    local close=make("TextButton",gui,{Text="Cerrar ESP",Size=UDim2.fromOffset(110,36),Position=UDim2.new(1,-120,0,90)})
    bind(close.Activated,stop)
end
