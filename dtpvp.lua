local P=game:GetService("Players")
local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local lp=P.LocalPlayer
local cam=workspace.CurrentCamera
local mouse=lp:GetMouse()

if getgenv and getgenv().dtpvp_loaded then pcall(function() getgenv().dtpvp_stop() end) end
if getgenv then getgenv().dtpvp_loaded=true end
local running=true
local menuOpen=true
if getgenv then getgenv().dtpvp_stop=function() running=false end end

local cfg={
    aimbot=true, range=1000, part="Head",
    noStun=true, ws=120, jp=180,
    esp=true, espDist=2000, espScale=1.6,
    fovEnabled=true, fovRadius=150,
    tracer=true
}
local keys={aimbot=Enum.KeyCode.E, esp=Enum.KeyCode.F}

local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end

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

-- NO-STUN HOOK
if hookfunction and newcclosure and getrawmetatable then
    pcall(function()
        local mt=getrawmetatable(game)
        local oldIdx=mt.__index
        setreadonly(mt,false)
        mt.__index=newcclosure(function(self,k)
            if cfg.noStun and menuOpen and k=="LoadAnimation" and typeof(self)=="Instance" and self:IsA("Animator") then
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

-- SILENT AIM (4 LỚP)
local aimWindow=0
pcall(function()
    local mt=getrawmetatable(game)
    local oldIdx=mt.__index
    local oldNewIdx=mt.__newindex
    local oldNamecall=mt.__namecall
    setreadonly(mt,false)

    mt.__index=newcclosure(function(self,k)
        if cfg.aimbot and menuOpen and tgt and tgt.Character then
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
        if k=="CFrame" and self==cam and cfg.aimbot and menuOpen and tgt and tgt.Character and tick()<aimWindow then
            local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
            if tPart then
                local toTgt=tPart.Position-v.Position
                if toTgt.Magnitude>0.1 and v.LookVector:Dot(toTgt.Unit)>0.55 then return end
            end
        end
        return oldNewIdx(self,k,v)
    end)

    mt.__namecall=newcclosure(function(self,...)
        local method=getnamecallmethod()
        if cfg.aimbot and menuOpen and tgt and tgt.Character and method=="FireServer" and typeof(self)=="Instance" and self:IsA("RemoteEvent") then
            local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
            local myRoot=hrp(lp.Character)
            if tPart and myRoot then
                local args={...}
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
        return oldNamecall(self,...)
    end)
    setreadonly(mt,true)
end)

task.spawn(function()
    while running and task.wait(.03) do
        if cfg.aimbot and menuOpen then tgt=pick() else tgt=nil end
    end
end)

local skillKeys={Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V,Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.R,Enum.KeyCode.T,Enum.KeyCode.Y,Enum.KeyCode.F,Enum.KeyCode.G}
task.spawn(function()
    while running and task.wait(.03) do
        if cfg.aimbot and menuOpen and tgt and tgt.Character then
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
    if not running or not menuOpen then return end
    local h=hum(lp.Character)
    if h then
        h.WalkSpeed=cfg.ws
        h.JumpPower=cfg.jp
        h.UseJumpPower=true
    end
end)

-- ESP + FOV + TRACER
local useDrawing=(typeof(Drawing)=="table")
local espData={}
local fovCircle=nil
local tracerLine=nil

if useDrawing then
    fovCircle=Drawing.new("Circle")
    fovCircle.Thickness=1.5; fovCircle.NumSides=60; fovCircle.Filled=false; fovCircle.Color=Color3.fromRGB(50,255,100); fovCircle.Transparency=0.5; fovCircle.Visible=false
    
    tracerLine=Drawing.new("Line")
    tracerLine.Thickness=2; tracerLine.Color=Color3.fromRGB(255,50,50); tracerLine.Transparency=0.8; tracerLine.Visible=false
end

local function addESP(plr)
    if plr==lp or espData[plr] or not useDrawing then return end
    espData[plr]={ n=Drawing.new("Text"), b=Drawing.new("Square"), hp=Drawing.new("Text") }
    espData[plr].n.Center=true; espData[plr].n.Outline=true; espData[plr].n.Size=14; espData[plr].n.Color=Color3.fromRGB(255,255,255)
    espData[plr].b.Thickness=1.5; espData[plr].b.Filled=false; espData[plr].b.Color=Color3.fromRGB(50,255,100)
    espData[plr].hp.Center=true; espData[plr].hp.Outline=true; espData[plr].hp.Size=12; espData[plr].hp.Color=Color3.fromRGB(60,220,120)
end
local function remESP(plr)
    if espData[plr] then
        espData[plr].n:Remove(); espData[plr].b:Remove(); espData[plr].hp:Remove()
        espData[plr]=nil
    end
end
for _,p in ipairs(P:GetPlayers()) do addESP(p) end
P.PlayerAdded:Connect(function(p) addESP(p); p.CharacterAdded:Connect(function() task.wait(1); remESP(p); addESP(p) end) end)
P.PlayerRemoving:Connect(remESP)

RS.RenderStepped:Connect(function()
    if not running then return end
    if fovCircle then
        if menuOpen and cfg.aimbot and cfg.fovEnabled then
            fovCircle.Visible=true; fovCircle.Position=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2); fovCircle.Radius=cfg.fovRadius
        else fovCircle.Visible=false end
    end
    for plr,d in pairs(espData) do
        local c=plr.Character; local h=c and hum(c); local r=c and hrp(c)
        if not menuOpen or not cfg.esp or not h or not r or h.Health<=0 then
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
    if tracerLine then
        if menuOpen and cfg.aimbot and cfg.tracer and tgt and tgt.Character then
            local tPart=tgt.Character:FindFirstChild(cfg.part) or hrp(tgt.Character)
            if tPart then
                local sp,onScreen=cam:WorldToViewportPoint(tPart.Position)
                if onScreen then
                    tracerLine.From=Vector2.new(cam.ViewportSize.X/2, cam.ViewportSize.Y/2)
                    tracerLine.To=Vector2.new(sp.X, sp.Y)
                    tracerLine.Visible=true
                else tracerLine.Visible=false end
            end
        else tracerLine.Visible=false end
    end
end)

-- ===== UI HIỆN ĐẠI =====
local parent=pcall(function()return game:GetService("CoreGui")end)and game:GetService("CoreGui")or lp:WaitForChild("PlayerGui")
local old=parent:FindFirstChild("dtpvp"); if old then old:Destroy() end
local g=Instance.new("ScreenGui"); g.Name="dtpvp"; g.ResetOnSpawn=false; g.IgnoreGuiInset=true; g.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; g.Parent=parent

-- Welcome Screen
local welcome=Instance.new("Frame")
welcome.Size=UDim2.fromOffset(300,120); welcome.Position=UDim2.new(0.5,-150,0.5,-60)
welcome.BackgroundColor3=Color3.fromRGB(15,18,15); welcome.BackgroundTransparency=1; welcome.Parent=g
Instance.new("UICorner",welcome).CornerRadius=UDim.new(0,16)
local wStr=Instance.new("UIStroke",welcome); wStr.Color=Color3.fromRGB(50,255,100); wStr.Transparency=1

local wTitle=Instance.new("TextLabel"); wTitle.Size=UDim2.new(1,0,0,40); wTitle.Position=UDim2.fromOffset(0,20); wTitle.BackgroundTransparency=1
wTitle.Text="DT PVP"; wTitle.TextColor3=Color3.fromRGB(50,255,100); wTitle.Font=Enum.Font.LuckiestGuy; wTitle.TextSize=32; wTitle.TextTransparency=1; wTitle.Parent=welcome

local wSub=Instance.new("TextLabel"); wSub.Size=UDim2.new(1,0,0,20); wSub.Position=UDim2.fromOffset(0,60); wSub.BackgroundTransparency=1
wSub.Text="Chào bạn đã đến với DT PVP!"; wSub.TextColor3=Color3.fromRGB(255,255,255); wSub.Font=Enum.Font.GothamBold; wSub.TextSize=14; wSub.TextTransparency=1; wSub.Parent=welcome

local wSub2=Instance.new("TextLabel"); wSub2.Size=UDim2.new(1,0,0,20); wSub2.Position=UDim2.fromOffset(0,80); wSub2.BackgroundTransparency=1
wSub2.Text="Cảm ơn bạn đã sử dụng <3"; wSub2.TextColor3=Color3.fromRGB(200,200,200); wSub2.Font=Enum.Font.Gotham; wSub2.TextSize=12; wSub2.TextTransparency=1; wSub2.Parent=welcome

-- Hiệu ứng Welcome
Tween:Create(welcome,TweenInfo.new(0.5),{BackgroundTransparency=0.1}):Play()
Tween:Create(wStr,TweenInfo.new(0.5),{Transparency=0.2}):Play()
Tween:Create(wTitle,TweenInfo.new(0.5),{TextTransparency=0}):Play()
Tween:Create(wSub,TweenInfo.new(0.5),{TextTransparency=0}):Play()
Tween:Create(wSub2,TweenInfo.new(0.5),{TextTransparency=0}):Play()
task.delay(3, function()
    Tween:Create(welcome,TweenInfo.new(0.5),{BackgroundTransparency=1}):Play()
    Tween:Create(wStr,TweenInfo.new(0.5),{Transparency=1}):Play()
    Tween:Create(wTitle,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    Tween:Create(wSub,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    Tween:Create(wSub2,TweenInfo.new(0.5),{TextTransparency=1}):Play()
    task.wait(0.5); welcome:Destroy()
end)

-- Main Menu
local f=Instance.new("Frame"); f.Size=UDim2.fromOffset(380,420); f.Position=UDim2.new(0,40,0,60); f.BackgroundColor3=Color3.fromRGB(15,18,15); f.Parent=g
Instance.new("UICorner",f).CornerRadius=UDim.new(0,16)
local st=Instance.new("UIStroke"); st.Color=Color3.fromRGB(50,255,100); st.Thickness=1.5; st.Transparency=.2; st.Parent=f

local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,50); header.BackgroundColor3=Color3.fromRGB(30,40,30); header.Parent=f
Instance.new("UICorner",header).CornerRadius=UDim.new(0,16)
local fixh=Instance.new("Frame"); fixh.Size=UDim2.new(1,0,0,16); fixh.Position=UDim2.new(0,0,1,-16); fixh.BackgroundColor3=Color3.fromRGB(30,40,30); fixh.Parent=header
local grad=Instance.new("UIGradient"); grad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(50,255,100)),ColorSequenceKeypoint.new(1,Color3.fromRGB(200,255,200))}); grad.Rotation=25; grad.Parent=header

local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-100,1,0); title.Position=UDim2.fromOffset(16,0); title.BackgroundTransparency=1; title.Text="DT PVP"; title.TextColor3=Color3.fromRGB(255,255,255); title.Font=Enum.Font.LuckiestGuy; title.TextSize=22; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=header
local ts=Instance.new("UIStroke"); ts.Color=Color3.fromRGB(0,50,10); ts.Thickness=1.5; ts.Transparency=.3; ts.Parent=title

local xBtn=Instance.new("TextButton"); xBtn.Size=UDim2.fromOffset(24,24); xBtn.Position=UDim2.new(1,-32,0.5,-12); xBtn.BackgroundColor3=Color3.fromRGB(220,60,80); xBtn.Text="X"; xBtn.TextColor3=Color3.fromRGB(255,255,255); xBtn.Font=Enum.Font.GothamBold; xBtn.TextSize=12; xBtn.Parent=header
Instance.new("UICorner",xBtn).CornerRadius=UDim.new(0,6)
xBtn.MouseButton1Click:Connect(function() for plr in pairs(espData) do remESP(plr) end; if fovCircle then fovCircle:Remove() end; if tracerLine then tracerLine:Remove() end; running=false; g:Destroy() end)

local mBtn=Instance.new("TextButton"); mBtn.Size=UDim2.fromOffset(24,24); mBtn.Position=UDim2.new(1,-62,0.5,-12); mBtn.BackgroundColor3=Color3.fromRGB(60,80,60); mBtn.Text="-"; mBtn.TextColor3=Color3.fromRGB(255,255,255); mBtn.Font=Enum.Font.GothamBold; mBtn.TextSize=16; mBtn.Parent=header
Instance.new("UICorner",mBtn).CornerRadius=UDim.new(0,6)

local tabBar=Instance.new("Frame"); tabBar.Size=UDim2.new(1,-20,0,32); tabBar.Position=UDim2.fromOffset(10,60); tabBar.BackgroundColor3=Color3.fromRGB(25,30,25); tabBar.Parent=f
Instance.new("UICorner",tabBar).CornerRadius=UDim.new(0,8)
local tabL=Instance.new("UIListLayout"); tabL.FillDirection=Enum.FillDirection.Horizontal; tabL.Padding=UDim.new(0,4); tabL.Parent=tabBar
local tabPad=Instance.new("UIPadding"); tabPad.PaddingLeft=UDim.new(0,6); tabPad.PaddingTop=UDim.new(0,4); tabPad.PaddingBottom=UDim.new(0,4); tabPad.Parent=tabBar

local minimized=false
mBtn.MouseButton1Click:Connect(function()
    minimized=not minimized
    tabBar.Visible=not minimized
    for _,p in pairs(pages)do p.Visible=false end
    if not minimized and pages[currentTab] then pages[currentTab].Visible=true end
    Tween:Create(f,TweenInfo.new(.2,Enum.EasingStyle.Quad),{Size=minimized and UDim2.fromOffset(380,50) or UDim2.fromOffset(380,420)}):Play()
end)

local tabs={} local pages={} local currentTab=1
local function makeTab(name,order,idx)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.fromOffset(80,24); btn.BackgroundColor3=Color3.fromRGB(40,50,40); btn.Text=name; btn.TextColor3=Color3.fromRGB(180,200,180); btn.Font=Enum.Font.GothamBold; btn.TextSize=11; btn.LayoutOrder=order; btn.AutoButtonColor=false; btn.Parent=tabBar
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,6)
    local page=Instance.new("ScrollingFrame"); page.Size=UDim2.new(1,-20,1,-110); page.Position=UDim2.fromOffset(10,100); page.BackgroundTransparency=1; page.ScrollBarThickness=2; page.ScrollBarImageColor3=Color3.fromRGB(50,255,100); page.Visible=false; page.Parent=f
    local pl=Instance.new("UIListLayout"); pl.Padding=UDim.new(0,6); pl.Parent=page
    tabs[idx]=btn; pages[idx]=page
    btn.MouseButton1Click:Connect(function()
        if minimized then return end
        currentTab=idx
        for i,b in ipairs(tabs)do
            if i==idx then b.BackgroundColor3=Color3.fromRGB(50,255,100); b.TextColor3=Color3.fromRGB(255,255,255); pages[i].Visible=true
            else b.BackgroundColor3=Color3.fromRGB(40,50,40); b.TextColor3=Color3.fromRGB(180,200,180); pages[i].Visible=false end
        end
    end)
    return page
end

local pageMain=makeTab("Chính",1,1)
local pageMove=makeTab("Di chuyển",2,2)
local pageKey=makeTab("Phím tắt",3,3)
pages[1].Visible=true
tabs[1].BackgroundColor3=Color3.fromRGB(50,255,100)
tabs[1].TextColor3=Color3.fromRGB(255,255,255)

local function section(par,label)
    local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,0,0,16); lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=Color3.fromRGB(150,255,180); lbl.Font=Enum.Font.GothamBlack; lbl.TextSize=10; lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=par
    local pad=Instance.new("UIPadding"); pad.PaddingLeft=UDim.new(0,4); pad.Parent=lbl
end

local function tog(par,lbl,init,cb)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,32); row.BackgroundColor3=Color3.fromRGB(25,32,25); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local l2=Instance.new("TextLabel"); l2.Size=UDim2.new(1,-50,1,0); l2.Position=UDim2.fromOffset(10,0); l2.BackgroundTransparency=1; l2.Text=lbl; l2.TextColor3=Color3.fromRGB(230,250,230); l2.TextXAlignment=Enum.TextXAlignment.Left; l2.Font=Enum.Font.GothamBold; l2.TextSize=12; l2.Parent=row
    local s=init
    local sw=Instance.new("Frame"); sw.Size=UDim2.fromOffset(36,18); sw.Position=UDim2.new(1,-44,0.5,-9); sw.BackgroundColor3=s and Color3.fromRGB(50,255,100) or Color3.fromRGB(45,55,45); sw.Parent=row
    Instance.new("UICorner",sw).CornerRadius=UDim.new(1,0)
    local kn=Instance.new("Frame"); kn.Size=UDim2.fromOffset(14,14); kn.Position=s and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7); kn.BackgroundColor3=Color3.fromRGB(255,255,255); kn.Parent=sw
    Instance.new("UICorner",kn).CornerRadius=UDim.new(1,0)
    row.MouseButton1Click:Connect(function()
        s=not s; sw.BackgroundColor3=s and Color3.fromRGB(50,255,100) or Color3.fromRGB(45,55,45)
        Tween:Create(kn,TweenInfo.new(.15),{Position=s and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7)}):Play()
        if cb then pcall(cb,s) end
    end)
end

local function slider(par,lbl,min,max,init,setter)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,44); row.BackgroundColor3=Color3.fromRGB(25,32,25); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local n=Instance.new("TextLabel"); n.Size=UDim2.new(1,-60,0,16); n.Position=UDim2.fromOffset(10,4); n.BackgroundTransparency=1; n.Text=lbl; n.TextColor3=Color3.fromRGB(230,250,230); n.TextXAlignment=Enum.TextXAlignment.Left; n.Font=Enum.Font.GothamBold; n.TextSize=11; n.Parent=row
    local v=Instance.new("TextLabel"); v.Size=UDim2.fromOffset(40,16); v.Position=UDim2.new(1,-50,0,4); v.BackgroundTransparency=1; v.Text=tostring(init); v.TextColor3=Color3.fromRGB(50,255,100); v.Font=Enum.Font.GothamBlack; v.TextSize=11; v.TextXAlignment=Enum.TextXAlignment.Right; v.Parent=row
    local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-20,0,6); bar.Position=UDim2.new(0,10,1,-16); bar.BackgroundColor3=Color3.fromRGB(45,55,45); bar.Parent=row
    Instance.new("UICorner",bar).CornerRadius=UDim.new(1,0)
    local pct=(init-min)/(max-min)
    local fill=Instance.new("Frame"); fill.Size=UDim2.new(pct,0,1,0); fill.BackgroundColor3=Color3.fromRGB(50,255,100); fill.Parent=bar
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
    UIS.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then update(i.Position.X) end end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
end

local bindTarget=nil
local function hkRow(par,lbl,keyName)
    local row=Instance.new("TextButton"); row.Size=UDim2.new(1,-4,0,32); row.BackgroundColor3=Color3.fromRGB(20,25,20); row.Text=""; row.AutoButtonColor=false; row.Parent=par
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local n=Instance.new("TextLabel"); n.Size=UDim2.new(1,-90,1,0); n.Position=UDim2.fromOffset(10,0); n.BackgroundTransparency=1; n.Text=lbl; n.TextColor3=Color3.fromRGB(200,230,200); n.TextXAlignment=Enum.TextXAlignment.Left; n.Font=Enum.Font.GothamBold; n.TextSize=11; n.Parent=row
    local k=Instance.new("TextButton"); k.Size=UDim2.fromOffset(70,20); k.Position=UDim2.new(1,-80,0.5,-10); k.BackgroundColor3=Color3.fromRGB(40,80,50); k.Text=keys[keyName].Name; k.TextColor3=Color3.fromRGB(50,255,100); k.Font=Enum.Font.GothamBlack; k.TextSize=11; k.AutoButtonColor=false; k.Parent=row
    Instance.new("UICorner",k).CornerRadius=UDim.new(0,4)
    k.MouseButton1Click:Connect(function()
        k.Text="..."
        bindTarget=function(kc) keys[keyName]=kc; k.Text=kc.Name end
    end)
end

section(pageMain,"CHỨC NĂNG CHÍNH")
tog(pageMain,"Silent Aim 360",true,function(x)cfg.aimbot=x end)
tog(pageMain,"No Stun (Không khựng)",true,function(x)cfg.noStun=x end)
tog(pageMain,"ESP (Thấy địch)",true,function(x)cfg.esp=x end)
tog(pageMain,"Tracer (Đường chỉa)",true,function(x)cfg.tracer=x end)
tog(pageMain,"FOV Circle",true,function(x)cfg.fovEnabled=x end)
slider(pageMain,"FOV Size",50,500,cfg.fovRadius,function(x)cfg.fovRadius=x end)

section(pageMove,"DI CHUYỂN")
slider(pageMove,"Tốc độ chạy",16,300,cfg.ws,function(x)cfg.ws=x end)
slider(pageMove,"Độ nhảy",50,300,cfg.jp,function(x)cfg.jp=x end)

section(pageKey,"PHÍM TẮT")
hkRow(pageKey,"Bật/tắt Aim","aimbot")
hkRow(pageKey,"Bật/tắt ESP","esp")

UIS.InputBegan:Connect(function(i,gp)
    if bindTarget then bindTarget(i.KeyCode); bindTarget=nil; return end
    if gp then return end
    if i.KeyCode==keys.aimbot then cfg.aimbot=not cfg.aimbot end
    if i.KeyCode==keys.esp then cfg.esp=not cfg.esp end
end)

-- ===== VẼ ICON ANIME BẰNG FRAME =====
local ov=Instance.new("TextButton"); ov.Size=UDim2.fromOffset(58,58); ov.Position=UDim2.new(1,-80,0,24); ov.BackgroundColor3=Color3.fromRGB(15,18,15); ov.Text=""; ov.AutoButtonColor=false; ov.Parent=g
Instance.new("UICorner",ov).CornerRadius=UDim.new(0,14)
local ovs=Instance.new("UIStroke"); ovs.Color=Color3.fromRGB(50,255,100); ovs.Thickness=1.5; ovs.Parent=ov
local ovg=Instance.new("UIGradient"); ovg.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(50,255,100)),ColorSequenceKeypoint.new(1,Color3.fromRGB(200,255,200))}); ovg.Rotation=45; ovg.Parent=ov

-- Vẽ mặt Anime
local face=Instance.new("Frame"); face.Size=UDim2.fromOffset(34,34); face.Position=UDim2.new(.5,-17,.5,-17); face.BackgroundColor3=Color3.fromRGB(255,230,210); face.BorderSizePixel=0; face.Parent=ov
Instance.new("UICorner",face).CornerRadius=UDim.new(1,0)
-- Tóc (viền ngoài)
local hair=Instance.new("Frame"); hair.Size=UDim2.fromOffset(40,20); hair.Position=UDim2.new(.5,-20,0,-4); hair.BackgroundColor3=Color3.fromRGB(60,40,80); hair.BorderSizePixel=0; hair.Parent=ov
Instance.new("UICorner",hair).CornerRadius=UDim.new(1,0)
-- Mắt trái
local eyeL=Instance.new("Frame"); eyeL.Size=UDim2.fromOffset(8,10); eyeL.Position=UDim2.new(0,10,0,16); eyeL.BackgroundColor3=Color3.fromRGB(60,100,180); eyeL.BorderSizePixel=0; eyeL.Parent=ov
Instance.new("UICorner",eyeL).CornerRadius=UDim.new(1,0)
-- Mắt phải
local eyeR=Instance.new("Frame"); eyeR.Size=UDim2.fromOffset(8,10); eyeR.Position=UDim2.new(1,-18,0,16); eyeR.BackgroundColor3=Color3.fromRGB(60,100,180); eyeR.BorderSizePixel=0; eyeR.Parent=ov
Instance.new("UICorner",eyeR).CornerRadius=UDim.new(1,0)
-- Đồng tử trái
local pupL=Instance.new("Frame"); pupL.Size=UDim2.fromOffset(3,4); pupL.Position=UDim2.new(0,12,0,19); pupL.BackgroundColor3=Color3.fromRGB(20,20,30); pupL.BorderSizePixel=0; pupL.Parent=ov
Instance.new("UICorner",pupL).CornerRadius=UDim.new(1,0)
-- Đồng tử phải
local pupR=Instance.new("Frame"); pupR.Size=UDim2.fromOffset(3,4); pupR.Position=UDim2.new(1,-16,0,19); pupR.BackgroundColor3=Color3.fromRGB(20,20,30); pupR.BorderSizePixel=0; pupR.Parent=ov
Instance.new("UICorner",pupR).CornerRadius=UDim.new(1,0)
-- Má hồng trái
local blushL=Instance.new("Frame"); blushL.Size=UDim2.fromOffset(6,3); blushL.Position=UDim2.new(0,8,0,28); blushL.BackgroundColor3=Color3.fromRGB(255,150,150); blushL.BackgroundTransparency=0.5; blushL.BorderSizePixel=0; blushL.Parent=ov
Instance.new("UICorner",blushL).CornerRadius=UDim.new(1,0)
-- Má hồng phải
local blushR=Instance.new("Frame"); blushR.Size=UDim2.fromOffset(6,3); blushR.Position=UDim2.new(1,-14,0,28); blushR.BackgroundColor3=Color3.fromRGB(255,150,150); blushR.BackgroundTransparency=0.5; blushR.BorderSizePixel=0; blushR.Parent=ov
Instance.new("UICorner",blushR).CornerRadius=UDim.new(1,0)

ov.MouseButton1Click:Connect(function()
    f.Visible=not f.Visible
    menuOpen=f.Visible
end)

task.spawn(function()
    while running and ov.Parent do
        task.wait(.15)
        local active = cfg.aimbot and menuOpen
        ovs.Color=active and Color3.fromRGB(50,255,100) or Color3.fromRGB(90,90,110)
        ovg.Enabled=active
    end
end)

-- Drag
local drag=false; local start; local spos
header.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true; start=i.Position; spos=f.Position end end)
UIS.InputChanged:Connect(function(i) if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then local d=i.Position-start; f.Position=UDim2.new(spos.X.Scale,spos.X.Offset+d.X,spos.Y.Scale,spos.Y.Offset+d.Y) end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=false end end)

print("[dt pvp] loaded | aim="..tostring(cfg.aimbot).." | nostun="..tostring(cfg.noStun).." | esp="..tostring(cfg.esp))
