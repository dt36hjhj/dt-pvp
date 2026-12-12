local P=game:GetService("Players")
local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local VIM=game:GetService("VirtualUser")
local CS=game:GetService("CollectionService")
local lp=P.LocalPlayer
local cam=workspace.CurrentCamera
local mouse=lp:GetMouse()

if getgenv and getgenv().dtpvp_loaded then pcall(function() getgenv().dtpvp_stop() end) end
if getgenv then getgenv().dtpvp_loaded=true end
local running=true
local activeTween=nil
local farmBV=nil
if getgenv then
    getgenv().dtpvp_stop=function()
        running=false
        if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
        if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
    end
end

local cfg={
    aimbot=true, range=1000, part="Head",
    noStun=true, ws=120, jp=180,
    esp=true, espDist=2000, espScale=1.6,
    fovEnabled=true, fovRadius=150,
    tracer=true,
    fruitEsp=true,
    fastAttack=true,
    -- Hitbox Config
    hitboxEnabled=false,
    hitboxSize=8,
    m1Expand=true,
    -- Farm Chest Config
    farmChest=false,
    farmTween=true,
    farmSpeed=300
}
local keys={aimbot=nil, esp=nil}

local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end

-- HITBOX M1 & ENEMY EXPANDER
task.spawn(function()
    while running and task.wait(0.5) do
        if cfg.hitboxEnabled then
            -- Expand Enemy Hitbox
            for _, p in ipairs(P:GetPlayers()) do
                if p ~= lp and p.Character then
                    for _, v in ipairs(p.Character:GetDescendants()) do
                        if v:IsA("BasePart") and (v.Name == "Head" or v.Name == "HumanoidRootPart" or v.Name == "UpperTorso" or v.Name == "Torso") then
                            pcall(function()
                                if not v:GetAttribute("oldSize") then
                                    v:SetAttribute("oldSize", v.Size)
                                end
                                v.Size = Vector3.new(cfg.hitboxSize, cfg.hitboxSize, cfg.hitboxSize)
                                v.Transparency = 0.5
                                v.CanCollide = false
                            end)
                        end
                    end
                end
            end
            -- Expand Local M1 Tool
            if cfg.m1Expand and lp.Character then
                local tool = lp.Character:FindFirstChildOfClass("Tool")
                if tool and tool:FindFirstChild("Handle") then
                    local handle = tool.Handle
                    pcall(function()
                        if not handle:GetAttribute("oldSize") then
                            handle:SetAttribute("oldSize", handle.Size)
                        end
                        handle.Size = Vector3.new(10, 10, 10)
                        handle.Transparency = 0.5
                        handle.CanCollide = false
                    end)
                end
            end
        else
            -- Restore Enemy Hitbox
            for _, p in ipairs(P:GetPlayers()) do
                if p ~= lp and p.Character then
                    for _, v in ipairs(p.Character:GetDescendants()) do
                        if v:IsA("BasePart") and v:GetAttribute("oldSize") then
                            pcall(function()
                                v.Size = v:GetAttribute("oldSize")
                                v.Transparency = 0
                                v.CanCollide = true
                                v:SetAttribute("oldSize", nil)
                            end)
                        end
                    end
                end
            end
            -- Restore Local Tool
            if lp.Character then
                for _, tool in ipairs(lp.Character:GetChildren()) do
                    if tool:IsA("Tool") and tool:FindFirstChild("Handle") then
                        local handle = tool.Handle
                        if handle:GetAttribute("oldSize") then
                            pcall(function()
                                handle.Size = handle:GetAttribute("oldSize")
                                handle.Transparency = 0
                                handle.CanCollide = true
                                handle:SetAttribute("oldSize", nil)
                            end)
                        end
                    end
                end
            end
        end
    end
end)

-- AIM / ESP LOGIC
local tgt=nil
local function pick()
    local myRoot=hrp(lp.Character); if not myRoot then return nil end
    local center=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
    local best, bd = nil, cfg.range
    for _,p in ipairs(P:GetPlayers()) do
        if p~=lp and p.Character then
            local h=hum(p.Character); local part=p.Character:FindFirstChild(cfg.part) or hrp(p.Character)
            if h and part and h.Health>0 then
                local d=(part.Position-myRoot.Position).Magnitude
                local sp,onScreen=cam:WorldToViewportPoint(part.Position)
                local screenDist=(Vector2.new(sp.X,sp.Y)-center).Magnitude
                if cfg.fovEnabled and onScreen and screenDist>cfg.fovRadius then continue end
                if d<bd then bd=d; best=p end
            end
        end
    end
    return best
end

if hookfunction and newcclosure and getrawmetatable then
    pcall(function()
        local mt=getrawmetatable(game)
        local oldIdx=mt.__index
        setreadonly(mt,false)
        mt.__index=newcclosure(function(self,k)
            if cfg.noStun and k=="LoadAnimation" and typeof(self)=="Instance" and self:IsA("Animator") then
                local animator=self
                return newcclosure(function(_,anim)
                    local track=oldIdx(animator,"LoadAnimation")(animator,anim)
                    local n=(anim and anim.Name or ""):lower()
                    if n:find("combat") or n:find("melee") or n:find("stun") or n:find("hit") then
                        pcall(function() track:AdjustSpeed(0) end)
                        pcall(function() task.delay(0.02,function() track:Stop(0) end) end)
                    end
                    return track
                end)
            end
            return oldIdx(self,k)
        end)
        setreadonly(mt,true)
    end)
end

local aimWindow=0
pcall(function()
    local mt=getrawmetatable(game)
    local oldIdx=mt.__index
    local oldNewIdx=mt.__newindex
    local oldNamecall=mt.__namecall
    setreadonly(mt,false)

    mt.__index=newcclosure(function(self,k)
        if cfg.aimbot and tgt and tgt.Character then
            local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
            local myRoot=hrp(lp.Character)
            if tPart and myRoot then
                if self==mouse then
                    if k=="Hit" then return CFrame.new(cam.CFrame.Position,tPart.Position) end
                    if k=="Target" then return tPart end
                    if k=="UnitRay" then
                        local o=cam.CFrame.Position
                        local d=tPart.Position-o
                        if d.Magnitude>0.01 then return Ray.new(o,d.Unit*2000) end
                    end
                end
                if k=="LookVector" and tick()<aimWindow then
                    local ok,pos=pcall(function() return self.Position end)
                    if ok and pos and (pos-myRoot.Position).Magnitude<15 then
                        local d=tPart.Position-pos
                        if d.Magnitude>0.1 then return d.Unit end
                    end
                end
            end
        end
        return oldIdx(self,k)
    end)

    mt.__newindex=newcclosure(function(self,k,v)
        if k=="CFrame" and self==cam and cfg.aimbot and tgt and tgt.Character and tick()<aimWindow then
            local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
            if tPart then
                local toTgt=tPart.Position-v.Position
                if toTgt.Magnitude>0.1 and v.LookVector:Dot(toTgt.Unit)>0.55 then return end
            end
        end
        return oldNewIdx(self,k,v)
    end)

    -- FAST ATTACK
    mt.__namecall=newcclosure(function(self,...)
        local method=getnamecallmethod()
        if method=="FireServer" and typeof(self)=="Instance" and self:IsA("RemoteEvent") then
            local args={...}
            local rName=string.lower(self.Name)
            if (rName:find("attack") or rName:find("m1") or rName:find("combat")) and cfg.fastAttack then
                for i=1,#args do
                    local a=args[i]
                    if type(a)=="number" and a>0 and a<2 then args[i]=0.01 end
                end
                return oldNamecall(self,table.unpack(args))
            end
            if cfg.aimbot and tgt and tgt.Character then
                local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
                local myRoot=hrp(lp.Character)
                if tPart and myRoot then
                    local changed=false
                    for i=1,#args do
                        local a=args[i]; local at=typeof(a)
                        if at=="Vector3" then
                            if math.abs(a.Magnitude-1)>0.15 then args[i]=tPart.Position else args[i]=(tPart.Position-myRoot.Position).Unit end
                            changed=true
                        elseif at=="CFrame" then
                            args[i]=CFrame.new(a.Position,tPart.Position)
                            changed=true
                        end
                    end
                    if changed then return oldNamecall(self,table.unpack(args)) end
                end
            end
            return oldNamecall(self,table.unpack(args))
        end
        return oldNamecall(self,...)
    end)
    setreadonly(mt,true)
end)

task.spawn(function()
    while running and task.wait(.03) do
        if cfg.aimbot then tgt=pick() else tgt=nil end
    end
end)

local skillKeys={Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V,Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.R,Enum.KeyCode.T,Enum.KeyCode.Y,Enum.KeyCode.F,Enum.KeyCode.G}
task.spawn(function()
    while running and task.wait(.03) do
        if cfg.aimbot and tgt and tgt.Character then
            local firing=false
            for _,key in ipairs(skillKeys)do
                if UIS:IsKeyDown(key) then firing=true;break end
            end
            if not firing and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then firing=true end
            if firing then aimWindow=tick()+.15 end
        end
    end
end)

RS.RenderStepped:Connect(function()
    if not running then return end
    local h=hum(lp.Character)
    if h then
        h.WalkSpeed=cfg.ws
        h.JumpPower=cfg.jp
        h.UseJumpPower=true
    end
end)

local useDrawing=(typeof(Drawing)=="table" or typeof(Drawing)=="userdata") and Drawing.new~=nil
local espData={}
local fruitESPs={}
local fovCircle=nil
local tracerLine=nil

if useDrawing then
    pcall(function()
        fovCircle=Drawing.new("Circle")
        fovCircle.Thickness=1.5; fovCircle.NumSides=60; fovCircle.Filled=false; fovCircle.Color=Color3.fromRGB(255,120,200); fovCircle.Transparency=0.5; fovCircle.Visible=false
        
        tracerLine=Drawing.new("Line")
        tracerLine.Thickness=2; tracerLine.Color=Color3.fromRGB(255,120,200); tracerLine.Transparency=0.8; tracerLine.Visible=false
    end)
end

local function addESP(plr)
    if plr==lp or espData[plr] or not useDrawing then return end
    pcall(function()
        espData[plr]={ n=Drawing.new("Text"), b=Drawing.new("Square"), hp=Drawing.new("Text") }
        espData[plr].n.Center=true; espData[plr].n.Outline=true; espData[plr].n.Size=14; espData[plr].n.Color=Color3.fromRGB(255,255,255)
        espData[plr].b.Thickness=1.5; espData[plr].b.Filled=false; espData[plr].b.Color=Color3.fromRGB(255,120,200)
        espData[plr].hp.Center=true; espData[plr].hp.Outline=true; espData[plr].hp.Size=12; espData[plr].hp.Color=Color3.fromRGB(60,220,120)
    end)
end
local function remESP(plr)
    if espData[plr] then
        pcall(function() espData[plr].n:Remove(); espData[plr].b:Remove(); espData[plr].hp:Remove() end)
        espData[plr]=nil
    end
end
for _,p in ipairs(P:GetPlayers()) do addESP(p) end
P.PlayerAdded:Connect(function(p) addESP(p); p.CharacterAdded:Connect(function() task.wait(1); remESP(p); addESP(p) end) end)
P.PlayerRemoving:Connect(remESP)

RS.RenderStepped:Connect(function()
    if not running then return end
    if fovCircle then
        pcall(function()
            if cfg.aimbot and cfg.fovEnabled then
                fovCircle.Visible=true; fovCircle.Position=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2); fovCircle.Radius=cfg.fovRadius
            else fovCircle.Visible=false end
        end)
    end
    for plr,d in pairs(espData) do
        local c=plr.Character; local h=c and hum(c); local r=c and hrp(c)
        if not cfg.esp or not h or not r or h.Health<=0 then
            d.n.Visible=false; d.b.Visible=false; d.hp.Visible=false
        else
            local dist=(r.Position-cam.CFrame.Position).Magnitude
            if dist>cfg.espDist then d.n.Visible=false; d.b.Visible=false; d.hp.Visible=false
            else
                local tl,onT=cam:WorldToViewportPoint(Vector3.new(r.Position.X,r.Position.Y+2,r.Position.Z))
                local br,onB=cam:WorldToViewportPoint(Vector3.new(r.Position.X,r.Position.Y-2.5,r.Position.Z))
                if onT and onB then
                    local h2=math.abs(br.Y-tl.Y)*cfg.espScale; local w2=h2*0.55
                    local cx=(tl.X+br.X)/2; local y1=tl.Y-(h2-math.abs(br.Y-tl.Y))/2

                    local tName = plr.Team and plr.Team.Name or ""
                    if tName == "Pirates" then
                        d.n.Color = Color3.fromRGB(255, 60, 60)
                    elseif tName == "Marines" then
                        d.n.Color = Color3.fromRGB(60, 120, 255)
                    else
                        d.n.Color = Color3.fromRGB(255, 255, 255)
                    end

                    d.n.Visible=true; d.n.Text=plr.Name.." ["..math.floor(dist).."m]"; d.n.Position=Vector2.new(cx,y1-16)
                    d.b.Visible=true; d.b.Size=Vector2.new(w2,h2); d.b.Position=Vector2.new(cx-w2/2,y1)
                    d.hp.Visible=true; d.hp.Text=tostring(math.ceil(h.Health)).." / "..tostring(math.ceil(h.MaxHealth))
                    local pct=h.Health/h.MaxHealth
                    d.hp.Color=pct>.5 and Color3.fromRGB(60,220,120) or pct>.2 and Color3.fromRGB(240,200,60) or Color3.fromRGB(240,70,70)
                    d.hp.Position=Vector2.new(cx,y1+h2+2)
                else d.n.Visible=false; d.b.Visible=false; d.hp.Visible=false end
            end
        end
    end
    
    -- TRACER
    if tracerLine then
        pcall(function()
            if cfg.aimbot and cfg.tracer and tgt and tgt.Character then
                local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
                if tPart then
                    local sp,onScreen=cam:WorldToViewportPoint(tPart.Position)
                    if onScreen then
                        tracerLine.From=Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                        tracerLine.To=Vector2.new(sp.X, sp.Y)
                        tracerLine.Visible=true
                    else tracerLine.Visible=false end
                else tracerLine.Visible=false end
            else tracerLine.Visible=false end
        end)
    end

    -- FRUIT ESP
    if useDrawing then
        for obj, d in pairs(fruitESPs) do
            if not obj or not obj.Parent then
                pcall(function() d:Remove() end)
                fruitESPs[obj]=nil
            end
        end
        for _, obj in ipairs(workspace:GetChildren()) do
            local isFruit = false
            if obj.Name == "Fruit" or (obj:IsA("Tool") and obj.Name:find("Fruit")) then isFruit = true end
            if isFruit then
                if not fruitESPs[obj] then
                    pcall(function()
                        fruitESPs[obj] = Drawing.new("Text")
                        fruitESPs[obj].Center = true
                        fruitESPs[obj].Outline = true
                        fruitESPs[obj].Size = 14
                        fruitESPs[obj].Color = Color3.fromRGB(255, 200, 50)
                    end)
                end
                if fruitESPs[obj] then
                    pcall(function()
                        local sp, onScreen = cam:WorldToViewportPoint(obj:GetPivot().Position)
                        if onScreen and cfg.fruitEsp then
                            fruitESPs[obj].Visible = true
                            fruitESPs[obj].Text = "[FRUIT] "..obj.Name
                            fruitESPs[obj].Position = Vector2.new(sp.X, sp.Y)
                        else
                            fruitESPs[obj].Visible = false
                        end
                    end)
                end
            end
        end
    end
end)

-- ===== UI =====
local parent=nil
if gethui then
    pcall(function() parent = gethui() end)
end
if not parent then
    pcall(function() parent = game:GetService("CoreGui") end)
    if not parent then parent = lp:WaitForChild("PlayerGui") end
end

local old=parent:FindFirstChild("dtpvp"); if old then old:Destroy() end
local g=Instance.new("ScreenGui"); g.Name="dtpvp"; g.ResetOnSpawn=false; g.IgnoreGuiInset=true; g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; g.Parent=parent

-- Welcome
local welcome=Instance.new("Frame")
welcome.Size=UDim2.fromOffset(300,120); welcome.Position=UDim2.new(0.5,-150,0.5,-60)
welcome.BackgroundColor3=Color3.fromRGB(25,15,35); welcome.BackgroundTransparency=1; welcome.Parent=g
Instance.new("UICorner",welcome).CornerRadius=UDim.new(0,16)
local wStr=Instance.new("UIStroke",welcome); wStr.Color=Color3.fromRGB(255,120,200); wStr.Transparency=1

local wTitle=Instance.new("TextLabel"); wTitle.Size=UDim2.new(1,0,0,40); wTitle.Position=UDim2.fromOffset(0,20); wTitle.BackgroundTransparency=1
wTitle.Text="DT PVP"; wTitle.TextColor3=Color3.fromRGB(255,120,200); wTitle.Font=Enum.Font.FredokaOne; wTitle.TextSize=36; wTitle.TextTransparency=1; wTitle.Parent=welcome

local wSub=Instance.new("TextLabel"); wSub.Size=UDim2.new(1,0,0,20); wSub.Position=UDim2.fromOffset(0,60); wSub.BackgroundTransparency=1
wSub.Text="Chào bạn đã đến với DT PVP!"; wSub.TextColor3=Color3.fromRGB(255,255,255); wSub.Font=Enum.Font.GothamBold; wSub.TextSize=14; wSub.TextTransparency=1; wSub.Parent=welcome

local wSub2=Instance.new("TextLabel"); wSub2.Size=UDim2.new(1,0,0,20); wSub2.Position=UDim2.fromOffset(0,85); wSub2.BackgroundTransparency=1
wSub2.Text="Cảm ơn bạn đã sử dụng <3"; wSub2.TextColor3=Color3.fromRGB(200,180,255); wSub2.Font=Enum.Font.Gotham; wSub2.TextSize=12; wSub2.TextTransparency=1; wSub2.Parent=welcome

Tween:Create(welcome,TweenInfo.new(0.5),{BackgroundTransparency=0.1}):Play()
Tween:Create(wStr,TweenInfo.new(0.5),{Transparency=0.2}):Play()
Tween:Create(wTitle,TweenInfo.new(0.5),{TextTransparency=0}):Play()
Tween:Create(wSub,TweenInfo.new(0.5),{TextTransparency=0}):Play()
Tween:Create(wSub2,TweenInfo.new(0.5),{TextTransparency=0}):Play()
task.delay(3, function()
    if not welcome or not welcome.Parent then return end
    Tween:Create(welcome,TweenInfo.new(0.5),{BackgroundTransparency=1}):Play()
    Tween:Create(wStr,TweenInfo.new(0.5),{Transparency=1}):Play()
    Tween:Create(wTitle,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    Tween:Create(wSub,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    Tween:Create(wSub2,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    task.wait(0.5); if welcome then welcome:Destroy() end
end)

local f=Instance.new("Frame"); f.Size=UDim2.fromOffset(400,490); f.Position=UDim2.new(0,40,0,40); f.BackgroundColor3=Color3.fromRGB(20,15,30); f.Parent=g
f.Active = true
Instance.new("UICorner",f).CornerRadius=UDim.new(0,16)
local st=Instance.new("UIStroke"); st.Color=Color3.fromRGB(255,120,200); st.Thickness=1.5; st.Transparency=.2; st.Parent=f

local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,50); header.BackgroundColor3=Color3.fromRGB(35,25,55); header.Parent=f
header.Active = true
Instance.new("UICorner",header).CornerRadius=UDim.new(0,16)
local fixh=Instance.new("Frame"); fixh.Size=UDim2.new(1,0,0,16); fixh.Position=UDim2.new(0,0,1,-16); fixh.BackgroundColor3=Color3.fromRGB(35,25,55); fixh.Parent=header
local grad=Instance.new("UIGradient"); grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,120,200)),ColorSequenceKeypoint.new(1,Color3.fromRGB(160,100,255))}); grad.Rotation=25; grad.Parent=header

local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-100,1,0); title.Position=UDim2.fromOffset(16,0); title.BackgroundTransparency=1; title.Text="DT PVP"; title.TextColor3=Color3.fromRGB(255,255,255); title.Font=Enum.Font.FredokaOne; title.TextSize=28; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=header
title.Active = false
local ts=Instance.new("UIStroke"); ts.Color=Color3.fromRGB(100,20,60); ts.Thickness=1.5; ts.Transparency=.3; ts.Parent=title

local xBtn=Instance.new("TextButton"); xBtn.Size=UDim2.fromOffset(24,24); xBtn.Position=UDim2.new(1,-32,0.5,-12); xBtn.BackgroundColor3=Color3.fromRGB(255,60,100); xBtn.Text="X"; xBtn.TextColor3=Color3.fromRGB(255,255,255); xBtn.Font=Enum.Font.GothamBold; xBtn.TextSize=14; xBtn.Parent=header
Instance.new("UICorner",xBtn).CornerRadius=UDim.new(0,6)
xBtn.MouseButton1Click:Connect(function() 
    for plr in pairs(espData) do remESP(plr) end
    for _,d in pairs(fruitESPs) do pcall(function() d:Remove() end) end
    table.clear(fruitESPs)
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    if tracerLine then pcall(function() tracerLine:Remove() end) end
    running=false
    if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
    if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
    g:Destroy() 
end)

local mBtn=Instance.new("TextButton"); mBtn.Size=UDim2.fromOffset(24,24); mBtn.Position=UDim2.new(1,-62,0.5,-12); mBtn.BackgroundColor3=Color3.fromRGB(80,60,120); mBtn.Text="-"; mBtn.TextColor3=Color3.fromRGB(255,255,255); mBtn.Font=Enum.Font.GothamBold; mBtn.TextSize=20; mBtn.Parent=header
Instance.new("UICorner",mBtn).CornerRadius=UDim.new(0,6)

local tabBar=Instance.new("Frame"); tabBar.Size=UDim2.new(1,-20,0,32); tabBar.Position=UDim2.fromOffset(10,60); tabBar.BackgroundColor3=Color3.fromRGB(30,20,45); tabBar.Parent=f
Instance.new("UICorner",tabBar).CornerRadius=UDim.new(0,8)
local tabL=Instance.new("UIListLayout"); tabL.FillDirection=Enum.FillDirection.Horizontal; tabL.Padding=UDim.new(0,3); tabL.Parent=tabBar
local tabPad=Instance.new("UIPadding"); tabPad.PaddingLeft=UDim.new(0,6); tabPad.PaddingTop=UDim.new(0,4); tabPad.PaddingBottom=UDim.new(0,4); tabPad.Parent=tabBar

local tabs={} local pages={} local currentTab=1

local minimized=false
mBtn.MouseButton1Click:Connect(function()
    minimized=not minimized
    tabBar.Visible=not minimized
    for _,p in pairs(pages)do p.Visible=false end
    if not minimized and pages[currentTab] then pages[currentTab].Visible=true end
    Tween:Create(f,TweenInfo.new(.2,Enum.EasingStyle.Quad),{Size=minimized and UDim2.fromOffset(400,50) or UDim2.fromOffset(400,490)}):Play()
end)

local function makeTab(name,order,idx)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.fromOffset(60,24); btn.BackgroundColor3=Color3.fromRGB(45,35,65); btn.Text=name; btn.TextColor3=Color3.fromRGB(200,180,220); btn.Font=Enum.Font.GothamBold; btn.TextSize=11; btn.LayoutOrder=order; btn.AutoButtonColor=false; btn.Parent=tabBar
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,6)
    local page=Instance.new("ScrollingFrame"); page.Size=UDim2.new(1,-20,1,-110); page.Position=UDim2.fromOffset(10,100); page.BackgroundTransparency=1; page.ScrollBarThickness=2; page.ScrollBarImageColor3=Color3.fromRGB(255,120,200); page.CanvasSize=UDim2.new(0,0,0,0); page.AutomaticCanvasSize=Enum.AutomaticSize.Y; page.Visible=false; page.Parent=f
    local pl=Instance.new("UIListLayout"); pl.Padding=UDim.new(0,6); pl.Parent=page
    tabs[idx]=btn; pages[idx]=page
    btn.MouseButton1Click:Connect(function()
        if minimized then return end
        currentTab=idx
        for i,b in ipairs(tabs)do
            if i==idx then b.BackgroundColor3=Color3.fromRGB(255,120,200); b.TextColor3=Color3.fromRGB(255,255,255); pages[i].Visible=true
            else b.BackgroundColor3=Color3.fromRGB(45,35,65); b.TextColor3=Color3.fromRGB(200,180,220); pages[i].Visible=false end
        end
    end)
    return page
end

local pageMain=makeTab("Chính",1,1)
local pageVisual=makeTab("Visual",2,2)
local pageMove=makeTab("Move",3,3)
local pageKey=makeTab("Key",4,4)
local pageFarm=makeTab("Farm",5,5)
pages[1].Visible=true
tabs[1].BackgroundColor3=Color3.fromRGB(255,120,200)
tabs[1].TextColor3=Color3.fromRGB(255,255,255)

local function section(par,label)
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,0,16); lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=Color3.fromRGB(255,160,220); lbl.Font=Enum.Font.GothamBlack; lbl.TextSize=11; lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=par
    local pad=Instance.new("UIPadding"); pad.PaddingLeft=UDim.new(0,4); pad.Parent=lbl
end

local function tog(par,lbl,init,cb)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,32); row.BackgroundColor3=Color3.fromRGB(30,20,45); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local l2=Instance.new("TextLabel"); l2.Size=UDim2.new(1,-50,1,0); l2.Position=UDim2.fromOffset(10,0); l2.BackgroundTransparency=1; l2.Text=lbl; l2.TextColor3=Color3.fromRGB(240,230,255); l2.TextXAlignment=Enum.TextXAlignment.Left; l2.Font=Enum.Font.GothamBold; l2.TextSize=13; l2.Parent=row
    local s=init
    local sw=Instance.new("Frame"); sw.Size=UDim2.fromOffset(36,18); sw.Position=UDim2.new(1,-44,0.5,-9); sw.BackgroundColor3=s and Color3.fromRGB(255,120,200) or Color3.fromRGB(50,40,70); sw.Parent=row
    Instance.new("UICorner",sw).CornerRadius=UDim.new(1,0)
    local kn=Instance.new("Frame"); kn.Size=UDim2.fromOffset(14,14); kn.Position=s and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7); kn.BackgroundColor3=Color3.fromRGB(255,255,255); kn.Parent=sw
    Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)
    row.MouseButton1Click:Connect(function()
        s=not s; sw.BackgroundColor3=s and Color3.fromRGB(255,120,200) or Color3.fromRGB(50,40,70)
        Tween:Create(kn,TweenInfo.new(.15),{Position=s and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7)}):Play()
        if cb then pcall(cb,s) end
    end)
end

local function slider(par,lbl,min,max,init,setter)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,44); row.BackgroundColor3=Color3.fromRGB(30,20,45); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local n=Instance.new("TextLabel"); n.Size=UDim2.new(1,-60,0,16); n.Position=UDim2.fromOffset(10,4); n.BackgroundTransparency=1; n.Text=lbl; n.TextColor3=Color3.fromRGB(240,230,255); n.TextXAlignment=Enum.TextXAlignment.Left; n.Font=Enum.Font.GothamBold; n.TextSize=12; n.Parent=row
    local v=Instance.new("TextLabel"); v.Size=UDim2.fromOffset(40,16); v.Position=UDim2.new(1,-50,0,4); v.BackgroundTransparency=1; v.Text=tostring(init); v.TextColor3=Color3.fromRGB(255,120,200); v.Font=Enum.Font.GothamBlack; v.TextSize=12; v.TextXAlignment=Enum.TextXAlignment.Right; v.Parent=row
    local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-20,0,6); bar.Position=UDim2.new(0,10,1,-16); bar.BackgroundColor3=Color3.fromRGB(50,40,70); bar.Parent=row
    Instance.new("UICorner",bar).CornerRadius=UDim.new(1,0)
    local pct=(init-min)/(max-min)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=Color3.fromRGB(255,120,200); fill.Parent=bar
    Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
    local knob=Instance.new("Frame"); knob.Size=UDim2.fromOffset(12,12); knob.Position=UDim2.new(pct,-6,.5,-6); knob.BackgroundColor3=Color3.fromRGB(255,255,255); knob.Parent=bar
    Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)
    local dragging=false
    local function update(x)
        local rel=math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
        local val=math.floor(min+(max-min)*rel+0.5)
        fill.Size=UDim2.new(rel,0,1,0); knob.Position=UDim2.new(rel,-6,.5,-6); v.Text=tostring(val); setter(val)
    end
    row.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true; update(i.Position.X) end end)
    UIS.InputChanged:Connect(function(i) if running and dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then update(i.Position.X) end end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
end

local bindTarget=nil
local function hkRow(par,lbl,keyName)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,32); row.BackgroundColor3=Color3.fromRGB(25,15,35); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local n=Instance.new("TextLabel"); n.Size=UDim2.new(1,-90,1,0); n.Position=UDim2.fromOffset(10,0); n.BackgroundTransparency=1; n.Text=lbl; n.TextColor3=Color3.fromRGB(220,200,240); n.TextXAlignment=Enum.TextXAlignment.Left; n.Font=Enum.Font.GothamBold; n.TextSize=12; n.Parent=row
    
    local k=Instance.new("TextButton"); k.Size=UDim2.fromOffset(70,20); k.Position=UDim2.new(1,-80,0.5,-10); k.BackgroundColor3=Color3.fromRGB(60,40,90); 
    k.Text = keys[keyName] and keys[keyName].Name or "Chưa đặt"
    k.TextColor3=Color3.fromRGB(255,120,200); k.Font=Enum.Font.GothamBlack; k.TextSize=12; k.AutoButtonColor=false; k.Parent=row
    Instance.new("UICorner",k).CornerRadius=UDim.new(0,4)
    
    k.MouseButton1Click:Connect(function()
        k.Text="Bấm phím..."
        bindTarget=function(kc) keys[keyName]=kc; k.Text=kc.Name end
    end)
end

section(pageMain,"CHỨC NĂNG CHÍNH")
tog(pageMain,"Silent Aim 360",true,function(x)cfg.aimbot=x end)
tog(pageMain,"Chống Khựng (No Stun)",true,function(x)cfg.noStun=x end)
tog(pageMain,"Fast Attack (Đánh Nhanh)",true,function(x)cfg.fastAttack=x end)

section(pageMain,"HITBOX EXPANDER")
tog(pageMain,"Bật Hitbox (Toàn Bộ)",false,function(x)cfg.hitboxEnabled=x end)
tog(pageMain,"Mở Rộng Vũ Khí M1",true,function(x)cfg.m1Expand=x end)
slider(pageMain,"Kích Thước Hitbox",3,50,cfg.hitboxSize,function(x)cfg.hitboxSize=x end)

section(pageVisual,"VISUAL & ESP")
tog(pageVisual,"ESP (Hiện Máu)",true,function(x)cfg.esp=x end)
tog(pageVisual,"Đường Chỉa (Tracer)",true,function(x)cfg.tracer=x end)
tog(pageVisual,"Fruit ESP (Xem Trái)",true,function(x)cfg.fruitEsp=x end)
tog(pageVisual,"Vòng Tròn FOV",true,function(x)cfg.fovEnabled=x end)

section(pageVisual,"TÙY CHỈNH KHOẢNG CÁCH")
slider(pageVisual,"Kích Thước FOV",50,500,cfg.fovRadius,function(x)cfg.fovRadius=x end)
slider(pageVisual,"Khoảng Cách Aim",100,2000,cfg.range,function(x)cfg.range=x end)
slider(pageVisual,"Khoảng Cách ESP",100,5000,cfg.espDist,function(x)cfg.espDist=x end)

section(pageMove,"DI CHUYỂN")
slider(pageMove,"Tốc Độ Chạy",16,300,cfg.ws,function(x)cfg.ws=x end)
slider(pageMove,"Độ Nhảy",50,300,cfg.jp,function(x)cfg.jp=x end)

section(pageKey,"PHÍM TẮT")
hkRow(pageKey,"Bật/Tắt Aim","aimbot")
hkRow(pageKey,"Bật/Tắt ESP","esp")

section(pageFarm,"FARM RƯƠNG")
tog(pageFarm,"Auto Farm Rương",false,function(x)
    cfg.farmChest=x
    if not x then
        if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
        if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
    end
end)
tog(pageFarm,"Bay Tween (An Toàn)",true,function(x)cfg.farmTween=x end)
slider(pageFarm,"Tốc Độ Bay",100,500,cfg.farmSpeed,function(x)cfg.farmSpeed=x end)

-- ===== FARM RƯƠNG (NHẸ, KHÔNG LAG, CHẠY ĐƯỢC TRÊN XENO) =====
local fallbackChests = {}
local lastFallbackScan = 0
local visitedChests = {}

local function isPlrObj(obj)
    for _, pl in ipairs(P:GetPlayers()) do
        if pl.Character and obj:IsDescendantOf(pl.Character) then return true end
    end
    return false
end

local function getChestTarget(obj)
    if not obj or not obj.Parent then return nil, nil end
    if obj:GetAttribute("IsDisabled") then return nil, nil end
    if visitedChests[obj] and tick() < visitedChests[obj] then return nil, nil end

    local ti = obj:FindFirstChildWhichIsA("TouchTransmitter", true)
    if ti and ti.Parent and ti.Parent:IsA("BasePart") then
        if ti.Parent.CanTouch == false then return nil, nil end
        return ti.Parent, ti.Parent.Position
    end

    if obj:IsA("BasePart") then
        if obj.CanTouch == false then return nil, nil end
        return obj, obj.Position
    elseif obj:IsA("Model") then
        local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
        local ok, pos = pcall(function() return obj:GetPivot().Position end)
        if part and part.CanTouch == false and not part:FindFirstChildOfClass("TouchTransmitter") then
            return nil, nil
        end
        return part, (part and part.Position) or (ok and pos) or nil
    end
    return nil, nil
end

local function getNearestChest(myPos)
    local pool = {}

    -- 1. Ưu tiên Tag _ChestTagged (Blox Fruits - không lag)
    local okTag, tagged = pcall(function() return CS:GetTagged("_ChestTagged") end)
    if okTag and tagged and #tagged > 0 then
        pool = tagged
    else
        -- 2. Thư mục ChestModels (không lag)
        local cm = workspace:FindFirstChild("ChestModels")
        if cm then
            pool = cm:GetChildren()
        else
            -- 3. Fallback cho map khác (quét tối đa 8 giây/lần để tránh lag)
            if tick() - lastFallbackScan >= 8 then
                lastFallbackScan = tick()
                table.clear(fallbackChests)
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if (obj:IsA("Model") or obj:IsA("BasePart")) and not isPlrObj(obj) then
                        local n = obj.Name:lower()
                        if n:match("^chest%d*$") or n:find("silverchest") or n:find("goldchest") or n:find("diamondchest") then
                            table.insert(fallbackChests, obj)
                        end
                    end
                end
            end
            pool = fallbackChests
        end
    end

    local bestObj, bestPart, bestPos, bestDist = nil, nil, nil, math.huge
    for _, obj in ipairs(pool) do
        local part, pos = getChestTarget(obj)
        if pos then
            local d = (pos - myPos).Magnitude
            if d < bestDist then
                bestDist = d
                bestObj = obj
                bestPart = part
                bestPos = pos
            end
        end
    end
    return bestObj, bestPart, bestPos, bestDist
end

task.spawn(function()
    while running do
        task.wait(0.1)
        if cfg.farmChest then
            local char = lp.Character
            local myRoot = hrp(char)
            local h = hum(char)
            if not myRoot or not h or h.Health <= 0 then
                if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
                if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
                task.wait(0.5)
                continue
            end

            local chestObj, chestPart, chestPos, dist = getNearestChest(myRoot.Position)
            if chestObj and chestPos then
                if cfg.farmTween then
                    if not farmBV or farmBV.Parent ~= myRoot then
                        if farmBV then pcall(function() farmBV:Destroy() end) end
                        farmBV = Instance.new("BodyVelocity")
                        farmBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
                        farmBV.Velocity = Vector3.new(0, 0, 0)
                        farmBV.Parent = myRoot
                    end

                    if dist > 6 then
                        local dur = math.clamp(dist / math.max(cfg.farmSpeed, 50), 0.05, 30)
                        activeTween = Tween:Create(myRoot, TweenInfo.new(dur, Enum.EasingStyle.Linear), {CFrame = CFrame.new(chestPos)})
                        activeTween:Play()
                        local tEnd = tick() + dur
                        while running and cfg.farmChest and tick() < tEnd do
                            if not chestObj.Parent or chestObj:GetAttribute("IsDisabled") or not myRoot.Parent or h.Health <= 0 then
                                break
                            end
                            task.wait(0.05)
                        end
                        if activeTween then pcall(function() activeTween:Cancel() end) activeTween = nil end
                    end

                    if running and cfg.farmChest and myRoot.Parent and h.Health > 0 then
                        myRoot.CFrame = CFrame.new(chestPos)
                    end
                else
                    myRoot.CFrame = CFrame.new(chestPos)
                end

                if firetouchinterest and chestPart then
                    pcall(firetouchinterest, myRoot, chestPart, 0)
                    pcall(firetouchinterest, myRoot, chestPart, 1)
                end
                visitedChests[chestObj] = tick() + 5
                task.wait(0.2)
            else
                if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
                if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
                task.wait(0.6)
            end
        else
            if activeTween then pcall(function() activeTween:Cancel() end) activeTween=nil end
            if farmBV then pcall(function() farmBV:Destroy() end) farmBV=nil end
            task.wait(0.2)
        end
    end
end)

UIS.InputBegan:Connect(function(i,gp)
    if not running then return end
    if bindTarget then bindTarget(i.KeyCode); bindTarget=nil; return end
    if gp then return end
    if keys.aimbot and i.KeyCode==keys.aimbot then cfg.aimbot=not cfg.aimbot end
    if keys.esp and i.KeyCode==keys.esp then cfg.esp=not cfg.esp end
end)

-- ===== ICON CHỮ <3 (DI CHUYỂN ĐƯỢC) =====
local ov=Instance.new("TextButton"); ov.Size=UDim2.fromOffset(58,58); ov.Position=UDim2.new(1,-80,0,24); ov.BackgroundColor3=Color3.fromRGB(20,15,30); ov.Text=""; ov.AutoButtonColor=false; ov.Parent=g
Instance.new("UICorner",ov).CornerRadius=UDim.new(0,14)
local ovs=Instance.new("UIStroke"); ovs.Color=Color3.fromRGB(255,120,200); ovs.Thickness=1.5; ovs.Parent=ov
local ovg=Instance.new("UIGradient"); ovg.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,120,200)),ColorSequenceKeypoint.new(1,Color3.fromRGB(160,100,255))}); ovg.Rotation=45; ovg.Parent=ov

local iconTxt=Instance.new("TextLabel")
iconTxt.Size=UDim2.new(1,0,1,0)
iconTxt.BackgroundTransparency=1
iconTxt.Text="<3"
iconTxt.TextColor3=Color3.fromRGB(255,120,200)
iconTxt.Font=Enum.Font.FredokaOne
iconTxt.TextSize=36
iconTxt.Parent=ov

local iconStroke=Instance.new("UIStroke")
iconStroke.Color=Color3.fromRGB(100,20,60)
iconStroke.Thickness=1.5
iconStroke.Transparency=0.3
iconStroke.Parent=iconTxt

local ovDragging=false
local ovDragMoved=false
local ovDragStart=nil
local ovStartPos=nil

ov.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        ovDragging=true
        ovDragMoved=false
        ovDragStart=input.Position
        ovStartPos=ov.Position
    end
end)

UIS.InputChanged:Connect(function(input)
    if not running or not ovDragging then return end
    if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
        local delta=input.Position-ovDragStart
        if delta.Magnitude>5 then
            ovDragMoved=true
            ov.Position=UDim2.new(ovStartPos.X.Scale, ovStartPos.X.Offset+delta.X, ovStartPos.Y.Scale, ovStartPos.Y.Offset+delta.Y)
        end
    end
end)

UIS.InputEnded:Connect(function(input)
    if not running then return end
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        if ovDragging then
            ovDragging=false
            if not ovDragMoved then
                f.Visible=not f.Visible
            end
        end
    end
end)

task.spawn(function()
    while running and ov.Parent do
        task.wait(.15)
        local active = cfg.aimbot
        ovs.Color=active and Color3.fromRGB(255,120,200) or Color3.fromRGB(90,90,110)
        iconTxt.TextColor3=active and Color3.fromRGB(255,120,200) or Color3.fromRGB(90,90,110)
        ovg.Enabled=active
    end
end)

-- ===== DRAG MENU CHUẨN =====
local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

local function updateDrag(input)
    local delta = input.Position - dragStart
    f.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = f.Position
        
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if running and input == dragInput and dragging then
        updateDrag(input)
    end
end)

print("[dt pvp] loaded")
