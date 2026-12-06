-- BOTOES DIAG v2 | coordenadas Vector2 corretas; erros incluidos no relatorio.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Workspace=game:GetService("Workspace")
local me=Players.LocalPlayer if not me then return end
local playerGui=me:WaitForChild("PlayerGui")
local env=_G
if type(getgenv)=="function"then local ok,v=pcall(getgenv)if ok and type(v)=="table"then env=v end end
local KEY="__NT_BUTTONS_DIAG_V1"
local old=env[KEY]if type(old)=="table"and type(old.close)=="function"then pcall(old.close)end
local state={alive=true,connections={},slots={},owned=setmetatable({},{__mode="k"}),npcs={},errors=0,errorDetails={},report=nil,pending={}}
env[KEY]=state
local function read(o,k)if not o then return nil end local ok,v=pcall(function()return o[k]end)if ok then return v end end
local function path(o)local ok,v=pcall(function()return o:GetFullName()end)return ok and v or"NA"end
local function short(v,n)if v==nil then return""end return tostring(v):sub(1,n or 160)end
local function fmt(v)return type(v)=="number"and string.format("%.3f",v)or"NA"end
local function vector(v)
    if v==nil then return"NA"end
    if typeof(v)=="Vector2"then return string.format("(%.2f,%.2f)",v.X,v.Y)end
    if typeof(v)=="Vector3"then return string.format("(%.2f,%.2f,%.2f)",v.X,v.Y,v.Z)end
    return short(v)
end
local function recordError(problem,stage)
    state.errors=state.errors+1
    local s=state.session
    local detail=string.format("+%.3f %s: %s",s and os.clock()-s.start or 0,stage or"callback",short(problem,600))
    if #state.errorDetails<20 then table.insert(state.errorDetails,detail)end
    if s and #s.lines<320 then table.insert(s.lines,"ERRO "..detail)end
    warn("[BOTOES DIAG v2] "..detail)
end
local function disconnect(list)for _,c in ipairs(list)do pcall(function()c:Disconnect()end)end end
local function connect(signal,callback,bucket)
    if not signal then return end
    local function wrapped(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then recordError(problem,"callback")end
    end
    state.owned[wrapped]=true
    local c=signal:Connect(wrapped)table.insert(bucket or state.connections,c)return c
end
local function log(text)
    local s=state.session if not s then return end
    if #s.lines>=320 then s.omitted=s.omitted+1 return end
    table.insert(s.lines,string.format("+%.3f %s",os.clock()-s.start,text))
end
local function attributes(o)
    local ok,all=pcall(function()return o:GetAttributes()end)if not ok then return"NA"end
    local result={}local count=0
    for k,v in pairs(all)do
        count=count+1 if count>12 then table.insert(result,"...")break end
        local t=type(v)
        local value=t=="boolean"or t=="number"or typeof(v)=="EnumItem"
        table.insert(result,short(k,50).."="..(value and tostring(v)or("<"..typeof(v)..">")))
    end
    table.sort(result)return table.concat(result," ")
end
local function playerCharacter(model)
    for _,p in ipairs(Players:GetPlayers())do if p.Character==model then return true end end
    return false
end
local function npcInfo(hum)
    local model=hum.Parent
    if not model or not model:IsA("Model")or playerCharacter(model)then return end
    local root=model:FindFirstChild("HumanoidRootPart")or model:FindFirstChild("Torso")
    return model,root
end
local function enroll(hum)
    if not hum:IsA("Humanoid")or state.npcs[hum]then return end
    local model=npcInfo(hum)if not model then return end
    local count=0 for _ in pairs(state.npcs)do count=count+1 end
    if count>=256 then state.npcLimit=true return end
    state.npcs[hum]=true
    if state.session and os.clock()<(state.spawnUntil or 0)then
        local _,root=npcInfo(hum)
        log("NPC_NOVO "..path(model).." raiz="..path(root).." pos="..vector(root and root.Position))
    end
end
local function npcCount()
    local count=0
    for hum in pairs(state.npcs)do
        if not hum:IsDescendantOf(Workspace)then state.npcs[hum]=nil
        elseif npcInfo(hum)then count=count+1 end
    end
    return count
end
local function snapshot(tag)
    local char=me.Character local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")local camera=Workspace.CurrentCamera
    local head=char and(char:FindFirstChild("Head")or root)
    local distance=camera and head and(camera.CFrame.Position-head.Position).Magnitude
    local flags={}
    for _,object in ipairs({me,char or false})do if object then
        for _,name in ipairs({"ShiftLockActive","IsShiftLocked","IsMouseLocked","MouseLocked","ShiftLocked"})do
            local ok,v=pcall(function()return object:GetAttribute(name)end)
            if ok and v~=nil then table.insert(flags,object.Name.."."..name.."="..tostring(v))end
        end
    end end
    log(tag.." NPCs="..npcCount().." CameraMode="..tostring(me.CameraMode).." MouseBehavior="..tostring(UIS.MouseBehavior)
        .." CameraType="..tostring(camera and camera.CameraType).." CameraSubject="..path(camera and camera.CameraSubject)
        .." dist_camera_cabeca="..fmt(distance).." auto="..tostring(hum and hum.AutoRotate)
        .." CameraOffset="..vector(hum and hum.CameraOffset).." pos="..vector(root and root.Position)
        .." frente_camera="..vector(camera and camera.CFrame.LookVector).." FLAGS "..table.concat(flags," "))
end
local gui=Instance.new("ScreenGui")gui.Name="NT_Botoes_Diag"gui.ResetOnSpawn=false gui.DisplayOrder=1100 gui.Parent=playerGui
local function own(o)return o==gui or o and o:IsDescendantOf(gui)end
local function visible(o)
    local node=o
    while node do
        if node:IsA("GuiObject")and node.Visible==false then return false end
        if node:IsA("ScreenGui")and node.Enabled==false then return false end
        node=node.Parent
    end
    return true
end
local function buttonAncestor(o)
    local node=o
    for _=1,12 do
        if not node or own(node)then return end
        if node:IsA("GuiButton")then return node end
        if node:IsA("ScreenGui")then return end
        node=node.Parent
    end
end
local roots={playerGui}
pcall(function()local core=game:GetService("CoreGui")if core then table.insert(roots,core)end end)
local function hitAt(position)
    local fallback
    for _,root in ipairs(roots)do
        local ok,list=pcall(function()return root:GetGuiObjectsAtPosition(position.X,position.Y)end)
        if ok and type(list)=="table"then
            for _,o in ipairs(list)do
                if own(o)and visible(o)then return nil,"painel"end
                if visible(o)then
                    local button=buttonAncestor(o)if button then return button,"GetGuiObjectsAtPosition"end
                    if not fallback and o:IsA("Frame")and o.Active then fallback=o end
                end
            end
        end
    end
    if fallback then return fallback,"Frame ativo"end
    -- Geometry fallback for executors whose hit-test API is unavailable.
    local inset=Vector2.new(0,0)pcall(function()inset=GuiService:GetGuiInset()end)
    local best,score
    for _,root in ipairs(roots)do
        local ok,list=pcall(function()return root:GetDescendants()end)
        if ok then for i,o in ipairs(list)do
            if i>2500 then break end
            if o:IsA("GuiButton")and not own(o)and visible(o)then
                local p,size=read(o,"AbsolutePosition"),read(o,"AbsoluteSize")
                local screen=o.Parent while screen and not screen:IsA("ScreenGui")do screen=screen.Parent end
                local offset=screen and screen.IgnoreGuiInset and Vector2.new(0,0)or inset
                local x,y=position.X-offset.X,position.Y-offset.Y
                if p and size and x>=p.X and y>=p.Y and x<=p.X+size.X and y<=p.Y+size.Y then
                    local rank=(read(screen,"DisplayOrder")or 0)*10000+(read(o,"ZIndex")or 1)
                    if not score or rank>score then best,score=o,rank end
                end
            end
        end end
    end
    return best,best and"geometria"or"nenhum botao encontrado"
end
local function callbacks(object,event)
    local signal=read(object,event)if not signal then return event..": ausente"end
    if type(getconnections)~="function"then return event..": getconnections indisponivel"end
    local ok,list=pcall(getconnections,signal)
    if not ok or type(list)~="table"then return event..": leitura indisponivel"end
    local lines={}local total=0
    for _,c in ipairs(list)do
        local f=read(c,"Function")
        if not(type(f)=="function"and state.owned[f])then
            total=total+1
            if #lines<12 then
                local source,line,scriptPath="NA","NA","NA"
                if type(f)=="function"then
                    if debug and type(debug.info)=="function"then
                        local success,a,b=pcall(debug.info,f,"sl")if success then source,line=tostring(a),tostring(b)end
                    elseif debug and type(debug.getinfo)=="function"then
                        local success,info=pcall(debug.getinfo,f,"S")if success and info then source=info.source line=tostring(info.linedefined)end
                    end
                    if type(getfenv)=="function"then
                        local success,context=pcall(getfenv,f)if success and type(context)=="table"then scriptPath=path(context.script)end
                    end
                end
                table.insert(lines,"  origem="..short(source,200).." linha="..line.." script="..scriptPath
                    .." Enabled="..tostring(read(c,"Enabled")).." Lua="..tostring(read(c,"LuaConnection")))
            end
        end
    end
    return event..": conexoes="..total..(#lines>0 and("\n"..table.concat(lines,"\n"))or"")
end
local function describe(object)
    local lines={path(object).." ["..object.ClassName.."]",
        "Text="..string.format("%q",short(read(object,"Text"))).." Image="..short(read(object,"Image")),
        "Visible="..tostring(read(object,"Visible")).." Active="..tostring(read(object,"Active"))
            .." Interactable="..tostring(read(object,"Interactable")).." AutoButtonColor="..tostring(read(object,"AutoButtonColor")),
        "pos="..vector(read(object,"AbsolutePosition")).." size="..vector(read(object,"AbsoluteSize")).." ATR "..attributes(object)}
    for _,event in ipairs({"Activated","MouseButton1Click","MouseButton1Down","InputBegan","InputEnded"})do table.insert(lines,callbacks(object,event))end
    local parent=object
    for _=1,4 do
        if not parent then break end
        local count=0
        for _,child in ipairs(parent:GetChildren())do
            if child:IsA("LocalScript")or child:IsA("ModuleScript")or child:IsA("Script")then
                table.insert(lines,"SCRIPT "..path(child).." ["..child.ClassName.."] Enabled="..tostring(read(child,"Enabled")))
                count=count+1 if count>=10 then break end
            end
        end
        parent=parent.Parent
    end
    return table.concat(lines,"\n")
end
local panel,status,captureButton,mini,popup
local function update()
    local spawn,shift=state.slots.spawn,state.slots.shift
    status.Text="Spawn: "..(spawn and spawn.object.Name or"—").."\nShift: "..(shift and shift.object.Name or"—")
    captureButton.Text=state.session and"Parar"or"Gravar"
end
local function start()
    if not state.alive then return end
    if state.session then return end
    state.report=nil state.pending={}
    state.session={start=os.clock(),lines={},omitted=0,actions=0}
    log("INICIO")snapshot("INICIAL")update()
end
local function finish(reason)
    local s=state.session if not s then return end
    snapshot("FINAL")
    local lines={"BOTOES DIAG v2 | PlaceId="..game.PlaceId.." GameId="..game.GameId,
        "Duracao="..fmt(os.clock()-s.start).."s fim="..reason.." acoes="..s.actions.." eventos="..#s.lines.." omitidos="..s.omitted.." erros="..state.errors,
        "Passivo: nao dispara callbacks/remotes nem altera botoes, camera ou personagem. Sem hooks.",
        "Leitura local; clique e mudancas proximas sao correlacao, nao confirmam o handler ou recebimento no servidor."}
    for _,key in ipairs({"spawn","shift"})do
        local slot=state.slots[key]
        table.insert(lines,"-- "..key:upper().." --")
        if slot then table.insert(lines,slot.description)else table.insert(lines,"Nao selecionado")end
    end
    if #state.errorDetails>0 then
        table.insert(lines,"-- ERROS --")
        for _,detail in ipairs(state.errorDetails)do table.insert(lines,detail)end
    end
    table.insert(lines,"-- LINHA DO TEMPO --")for _,line in ipairs(s.lines)do table.insert(lines,line)end
    state.report=table.concat(lines,"\n")state.session=nil state.pending={}state.selecting=nil
    update()
end
local function action(key,event)
    local s=state.session local slot=state.slots[key]if not s or not slot then return end
    log(key:upper().." EVENTO "..event)
    local now=os.clock()
    if now-(slot.lastAction or -10)<.12 then return end
    slot.lastAction=now s.actions=s.actions+1
    if key=="spawn"then state.spawnUntil=now+3 end
    snapshot(key:upper().." ANTES/INSTANTE evento="..event)
    for _,delay in ipairs({.05,.2,.6,1.2,2.5})do
        if #state.pending<32 then table.insert(state.pending,{at=now+delay,tag=key:upper().." DEPOIS +"..fmt(delay)})end
    end
end
local function selectSlot(key,object,method)
    if not state.alive then return end
    if not state.session then start()end
    local previous=state.slots[key]if previous then disconnect(previous.connections)end
    local slot={object=object,connections={},description=path(object).." ["..object.ClassName.."]"}state.slots[key]=slot
    local described,description=pcall(describe,object)
    if described then slot.description=description
    else
        recordError(description,"metadados "..key)
        slot.description=slot.description.."\nMETADADOS_INDISPONIVEIS "..short(description,300)
    end
    state.selecting=nil log("SELECAO "..key.." metodo="..method.." "..path(object))
    for _,event in ipairs({"Activated","MouseButton1Click","MouseButton1Down"})do
        local signal=read(object,event)if signal then connect(signal,function()action(key,event)end,slot.connections)end
    end
    connect(read(object,"InputBegan"),function(input)
        if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then action(key,"InputBegan")end
    end,slot.connections)
    for _,property in ipairs({"Text","Image","Visible","Active","Interactable"})do
        local ok,signal=pcall(function()return object:GetPropertyChangedSignal(property)end)
        if ok then connect(signal,function()log(key:upper().." PROP "..property.."="..short(read(object,property)))end,slot.connections)end
    end
    action(key,"toque de selecao")
    -- Keep the panel hidden until release so the original activation still completes.
    mini.Text=key:upper().." OK · ABRIR"update()
end
local function ui(class,properties,parent)
    local o=Instance.new(class)for k,v in pairs(properties)do o[k]=v end o.Parent=parent return o
end
panel=ui("Frame",{Size=UDim2.fromOffset(310,249),Position=UDim2.fromOffset(14,80),BackgroundColor3=Color3.fromRGB(19,21,27),BorderSizePixel=0},gui)
ui("UICorner",{CornerRadius=UDim.new(0,10)},panel)
local function label(text,x,y,w,h,parent)return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
    BackgroundTransparency=1,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(213,220,231),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},parent or panel)end
local function button(name,text,x,y,w,parent)
    local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,31),
        BackgroundColor3=Color3.fromRGB(35,39,49),BorderSizePixel=0,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(238,242,249)},parent or panel)
    ui("UICorner",{CornerRadius=UDim.new(0,7)},b)return b
end
local title=label("BOTOES / DEBUG v2",12,0,210,36)title.Active=true
local hide=button("Hide","−",242,3,25)local close=button("Close","×",273,3,25)
status=label("",12,39,286,43)
local spawnPick=button("SelectSpawn","Selecionar Spawn",12,92,138)
local shiftPick=button("SelectShift","Selecionar Shift",160,92,138)
captureButton=button("Capture","Gravar",12,134,138)local reportButton=button("Report","Relatorio",160,134,138)
label("Selecione e toque no botao original.",12,176,286,25)
local unload=button("Unload","Unload",12,208,286)
mini=button("Mini","BOTOES",14,80,135,gui)mini.Visible=false
local function beginSelect(key)
    start()state.selecting=key panel.Visible=false mini.Visible=true mini.Text="TOQUE "..key:upper()
end
connect(spawnPick.Activated,function()beginSelect("spawn")end)
connect(shiftPick.Activated,function()beginSelect("shift")end)
connect(captureButton.Activated,function()if state.session then finish("parado")else start()end end)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true mini.Text="BOTOES"end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false state.selecting=nil end)
local function showReport()
    if state.session then finish("relatorio")end
    if not state.report then status.Text="Primeiro selecione os botoes."return end
    if popup then popup:Destroy()end
    local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    local w,h=math.max(200,math.min(720,view.X-24)),math.max(180,math.min(420,view.Y-28))
    popup=ui("Frame",{Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(19,21,27),BorderSizePixel=0},gui)
    local copy=button("Copy","Copiar",12,8,95,popup)local done=button("Done","Fechar",w-107,8,95,popup)
    local scroll=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),BackgroundColor3=Color3.fromRGB(26,29,36),BorderSizePixel=0,
        CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=5},popup)
    local box=ui("TextBox",{Text=state.report,ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,Size=UDim2.new(1,-12,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,Font=Enum.Font.Code,TextSize=11,TextColor3=Color3.fromRGB(223,230,240),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},scroll)
    connect(copy.Activated,function()
        if type(setclipboard)=="function"then local ok=pcall(setclipboard,state.report)if ok then copy.Text="Copiado"return end end
        box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 copy.Text="Selecionado"
    end)
    connect(done.Activated,function()if popup then popup:Destroy()popup=nil end end)
end
connect(reportButton.Activated,showReport)
local dragging
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end
end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-dragging.start local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+delta.X,0,math.max(0,view.X-310)),math.clamp(dragging.position.Y.Offset+delta.Y,0,math.max(0,view.Y-36)))
    mini.Position=panel.Position
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
connect(UIS.InputBegan,function(input,processed)
    if not state.selecting or input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    local target,method=hitAt(input.Position)
    if target then selectSlot(state.selecting,target,method)
    elseif method~="painel"then mini.Text="TOQUE NO BOTAO"log("SEM_SELECAO "..method)end
end)
connect(Workspace.DescendantAdded,enroll)
connect(RunService.Heartbeat,function()
    if not state.session then return end
    local now=os.clock()
    for i=#state.pending,1,-1 do
        local item=state.pending[i]if now>=item.at then table.remove(state.pending,i)snapshot(item.tag)end
    end
    if now-state.session.start>=90 then finish("90 segundos")end
end)
state.close=function()
    if not state.alive then return end
    if state.session then finish("unload")end
    state.alive=false state.pending={}state.selecting=nil
    disconnect(state.connections)
    for _,slot in pairs(state.slots)do disconnect(slot.connections)end
    state.connections={}state.slots={}state.npcs={}state.owned={}
    gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
    print("[BOTOES DIAG v2] unload completo")
end
connect(unload.Activated,state.close)connect(close.Activated,state.close)connect(gui.Destroying,state.close)
for _,o in ipairs(Workspace:GetDescendants())do if o:IsA("Humanoid")then enroll(o)end end
state.select=selectSlot state.hitAt=hitAt state.finish=finish state.start=start state.gui=gui
update()
print("[BOTOES DIAG v2] carregado | selecione Spawn e Shift; toque nos botoes originais; copie Relatorio")
