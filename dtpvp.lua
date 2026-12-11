local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local P=game:GetService("Players")
local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local lp=P.LocalPlayer
local cam=workspace.CurrentCamera
local mouse=lp:GetMouse()

local cfg={
    aimbot=true, range=1000, part="Head",
    noStun=true, ws=120, jp=180,
    esp=true, espDist=2000, espScale=1.6,
    fovEnabled=true, fovRadius=150,
    tracer=true
}

local function hum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function hrp(c) return c and c:FindFirstChild("HumanoidRootPart") end

-- ===== FIX LAG NHẸ (KHÔNG QUÉT MAP) =====
local function applyLowGFX()
    local lighting = game:GetService("Lighting")
    lighting.GlobalShadows = false
    lighting.FogEnd = 100000
    for _,v in pairs(lighting:GetChildren()) do
        if v:IsA("PostEffect") or v:IsA("Atmosphere") then v.Enabled = false end
    end
    -- Tắt bóng của tất cả vật thể (nhẹ hơn đổi Material)
    for _,v in pairs(workspace:GetDescendants()) do
        if v:IsA("BasePart") then
            pcall(function() v.CastShadow = false end)
        end
    end
end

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

    mt.__namecall=newcclosure(function(self,...)
        local method=getnamecallmethod()
        if cfg.aimbot and tgt and tgt.Character and method=="FireServer" and typeof(self)=="Instance" and self:IsA("RemoteEvent") then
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
    while task.wait(.03) do
        if cfg.aimbot then tgt=pick() else tgt=nil end
    end
end)

local skillKeys={Enum.KeyCode.Z,Enum.KeyCode.X,Enum.KeyCode.C,Enum.KeyCode.V,Enum.KeyCode.Q,Enum.KeyCode.E,Enum.KeyCode.R,Enum.KeyCode.T,Enum.KeyCode.Y,Enum.KeyCode.F,Enum.KeyCode.G}
task.spawn(function()
    while task.wait(.03) do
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
    local h=hum(lp.Character)
    if h then
        h.WalkSpeed=cfg.ws
        h.JumpPower=cfg.jp
        h.UseJumpPower=true
    end
end)

local useDrawing=(typeof(Drawing)=="table")
local espData={}
local fovCircle=nil
local tracerLine=nil

if useDrawing then
    fovCircle=Drawing.new("Circle")
    fovCircle.Thickness=1.5; fovCircle.NumSides=60; fovCircle.Filled=false; fovCircle.Color=Color3.fromRGB(255,120,200); fovCircle.Transparency=0.5; fovCircle.Visible=false
    
    tracerLine=Drawing.new("Line")
    tracerLine.Thickness=2; tracerLine.Color=Color3.fromRGB(255,120,200); tracerLine.Transparency=0.8; tracerLine.Visible=false
end

local function addESP(plr)
    if plr==lp or espData[plr] or not useDrawing then return end
    espData[plr]={ n=Drawing.new("Text"), b=Drawing.new("Square"), hp=Drawing.new("Text") }
    espData[plr].n.Center=true; espData[plr].n.Outline=true; espData[plr].n.Size=14; espData[plr].n.Color=Color3.fromRGB(255,255,255)
    espData[plr].b.Thickness=1.5; espData[plr].b.Filled=false; espData[plr].b.Color=Color3.fromRGB(255,120,200)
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
    if fovCircle then
        if cfg.aimbot and cfg.fovEnabled then
            fovCircle.Visible=true; fovCircle.Position=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2); fovCircle.Radius=cfg.fovRadius
        else fovCircle.Visible=false end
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
        if cfg.aimbot and cfg.tracer and tgt and tgt.Character then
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

-- ===== UI (RAYFIELD) =====
local Window = Rayfield:CreateWindow({
    Name = "dt pvp",
    LoadingTitle = "dt pvp loading...",
    LoadingSubtitle = "by Sam",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

local Tab = Window:CreateTab("Chính", 4483362458)
local TabMove = Window:CreateTab("Di chuyển", 4483362458)
local TabGfx = Window:CreateTab("Đồ họa", 4483362458)

Tab:CreateSection("Chức năng chính")
Tab:CreateToggle({
    Name = "Silent Aim 360",
    CurrentValue = true,
    Flag = "Aimbot",
    Callback = function(Value) cfg.aimbot = Value end,
})
Tab:CreateToggle({
    Name = "No Stun (Không khựng)",
    CurrentValue = true,
    Flag = "NoStun",
    Callback = function(Value) cfg.noStun = Value end,
})
Tab:CreateToggle({
    Name = "ESP (Hiện máu)",
    CurrentValue = true,
    Flag = "ESP",
    Callback = function(Value) cfg.esp = Value end,
})
Tab:CreateToggle({
    Name = "Tracer (Đường chỉa)",
    CurrentValue = true,
    Flag = "Tracer",
    Callback = function(Value) cfg.tracer = Value end,
})
Tab:CreateToggle({
    Name = "Vòng tròn FOV",
    CurrentValue = true,
    Flag = "FOV",
    Callback = function(Value) cfg.fovEnabled = Value end,
})

Tab:CreateSection("Tùy chỉnh khoảng cách")
Tab:CreateSlider({
    Name = "Kích thước FOV",
    Range = {50, 500},
    Increment = 10,
    Suffix = "px",
    CurrentValue = 150,
    Flag = "FOVSize",
    Callback = function(Value) cfg.fovRadius = Value end,
})
Tab:CreateSlider({
    Name = "Khoảng cách Aim",
    Range = {100, 2000},
    Increment = 50,
    Suffix = "m",
    CurrentValue = 1000,
    Flag = "AimRange",
    Callback = function(Value) cfg.range = Value end,
})
Tab:CreateSlider({
    Name = "Khoảng cách ESP",
    Range = {100, 5000},
    Increment = 100,
    Suffix = "m",
    CurrentValue = 2000,
    Flag = "ESPDist",
    Callback = function(Value) cfg.espDist = Value end,
})

TabMove:CreateSlider({
    Name = "Tốc độ chạy",
    Range = {16, 300},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = 120,
    Flag = "Speed",
    Callback = function(Value) cfg.ws = Value end,
})
TabMove:CreateSlider({
    Name = "Độ nhảy",
    Range = {50, 300},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = 180,
    Flag = "Jump",
    Callback = function(Value) cfg.jp = Value end,
})

TabGfx:CreateToggle({
    Name = "Fix Lag (Bật lên là mượt)",
    CurrentValue = false,
    Flag = "FixLag",
    Callback = function(Value) 
        if Value then applyLowGFX() end 
    end,
})

Rayfield:Notify({
    Title = "dt pvp",
    Content = "Chào bạn đã đến với DT PVP!",
    Duration = 5,
    Image = 4483362458,
})
