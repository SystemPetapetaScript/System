--[[
    MorrowMart LITE
    Chỉ giữ: ESP kẻ thù (chams 7 màu xuyên tường + tên) | ESP vật phẩm (chữ nhỏ, nhẹ)
             Độ sáng 3 cấp | Xoá sương mù | Xoá đèn đỏ sự kiện
    Giao diện OrionLib + nút avatar có viền (như bản gốc).
]]

-- Avatar nút mở menu (hiện khi menu bị ẩn). Để trống URL/ID thì dùng ảnh đại diện Roblox của bạn.
local AVATAR_IMAGE_URL = "https://raw.githubusercontent.com/devthleiuem/System/refs/heads/main/pic.jpg"
local AVATAR_ASSET_ID  = ""
local BORDER_IMAGE_URL = ""   -- để trống = viền đen mỏng như PetaPeta (điền link PNG trong suốt nếu muốn viền ảnh)
local BORDER_ASSET_ID  = ""
local BORDER_EXTRA     = 10   -- viền lớn hơn avatar bao nhiêu pixel

-- chụp lại các GUI có sẵn để sau này tìm đúng cửa sổ Orion
local guiBefore = {}
do
    local roots = {}
    local okH, hui = pcall(function() return gethui and gethui() end)
    if okH and hui then table.insert(roots, hui) end
    table.insert(roots, game:GetService("CoreGui"))
    for _, root in ipairs(roots) do
        pcall(function()
            for _, g in ipairs(root:GetChildren()) do guiBefore[g] = true end
        end)
    end
end

local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/devthleiuem/System/refs/heads/main/OrionLib.lua"))()

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local CoreGui     = game:GetService("CoreGui")
local Lighting    = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer

if getgenv and getgenv().MM_LITE_UNLOAD then pcall(getgenv().MM_LITE_UNLOAD) end

----------------------------------------------------------------------
-- Cấu hình
----------------------------------------------------------------------
local Cfg = {
    Enemy     = true,
    Item      = true,
    ItemMax   = 250,    -- chỉ hiện vật phẩm trong khoảng này (giảm lag)
    ItemText  = 11,     -- cỡ chữ vật phẩm
    EnemyMax  = 3000,
    Level     = "Tắt",  -- Tắt / Thấp / Vừa / Cao
    NoFog     = true,
    NoRed     = true,
}

local MOB_NAMES = {
    ["babadook"] = true, ["conezone"] = true, ["restocker"] = true,
    ["sunman"] = true, ["the locust"] = true, ["littlegirl"] = true,
}
local SOLDIER_KEYS = { "soldier", "sniper", "marksman", "rifle", "gunner", "shooter" }
local BLACKLIST    = { "door", "elevator", "button", "lever", "switch", "register", "checkout", "exit", "gate", "vent" }

local LEVELS = {
    ["Thấp"] = { Brightness = 1.5, Ambient = 60,  Exposure = 0.15 },
    ["Vừa"]  = { Brightness = 2.0, Ambient = 95,  Exposure = 0.35 },
    ["Cao"]  = { Brightness = 2.6, Ambient = 130, Exposure = 0.55 },
}
local LEVEL_ORDER = { "Tắt", "Thấp", "Vừa", "Cao" }

----------------------------------------------------------------------
-- Container
----------------------------------------------------------------------
local function getContainer()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    if pcall(function() return CoreGui.Name end) then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local Folder = Instance.new("Folder")
Folder.Name = "MM_LITE"
Folder.Parent = getContainer()

local Conns, Unloaded = {}, false
local Enemies, Items = {}, {}      -- [instance] = true / prompt
local EnemyVis, ItemVis = {}, {}   -- [instance] = {...}
local HL_LIMIT, HLCount = 28, 0    -- Roblox giới hạn ~31 Highlight cùng lúc

----------------------------------------------------------------------
-- Tiện ích
----------------------------------------------------------------------
local function getRoot()
    local c = LocalPlayer.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getAdornee(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        return inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart")
            or inst:FindFirstChild("Head") or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    if inst:IsA("Tool") then
        return inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
    end
end

local function isEnemy(model)
    local n = model.Name:lower()
    if MOB_NAMES[n] or model:GetAttribute("MonsterId") ~= nil then return true end
    local mf = workspace:FindFirstChild("Monsters")
    if mf and model:IsDescendantOf(mf) then return true end
    for _, k in ipairs(SOLDIER_KEYS) do
        if n:find(k, 1, true) then return true end
    end
    return false
end

----------------------------------------------------------------------
-- Quét workspace (1 lần + theo sự kiện, chia nhỏ để không giật)
----------------------------------------------------------------------
local RedLights = {}   -- [light] = enabled gốc

local function isRedish(c)
    return c.R > 0.55 and c.G < 0.35 and c.B < 0.35
end

local function classify(d)
    if d:IsA("Humanoid") then
        local m = d.Parent
        if m and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) and isEnemy(m) then
            Enemies[m] = true
        end
    elseif d:IsA("Model") then
        local p = d.Parent
        if p and p.Name == "Monsters" and p.Parent == workspace then Enemies[d] = true end
    elseif d:IsA("Tool") then
        if not Players:GetPlayerFromCharacter(d.Parent) then Items[d] = d end
    elseif d:IsA("ProximityPrompt") then
        local p = d.Parent
        if p and p:IsA("Attachment") then p = p.Parent end
        if p and (p:IsA("BasePart") or p:IsA("Model")) then
            local target = p
            if p:IsA("BasePart") then
                local m = p:FindFirstAncestorOfClass("Model")
                if m and not m:FindFirstChildOfClass("Humanoid") then
                    local ok, size = pcall(m.GetExtentsSize, m)
                    if ok and size.Magnitude < 25 then target = m end
                end
            end
            if not target:FindFirstChildOfClass("Humanoid") then Items[target] = d end
        end
    elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
        if isRedish(d.Color) then RedLights[d] = d.Enabled end
    end
end

table.insert(Conns, workspace.DescendantAdded:Connect(function(d) pcall(classify, d) end))

task.spawn(function()
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if Unloaded then return end
        pcall(classify, d)
        n += 1
        if n % 500 == 0 then task.wait() end
    end
end)

----------------------------------------------------------------------
-- ESP kẻ thù: Highlight xuyên tường (7 màu) + tên trên đầu
----------------------------------------------------------------------
local function destroyEnemyVis(m)
    local v = EnemyVis[m]
    if not v then return end
    if v.hl then v.hl:Destroy() HLCount = math.max(0, HLCount - 1) end
    if v.gui then v.gui:Destroy() end
    EnemyVis[m] = nil
end

local function makeBillboard(adornee, size, offset)
    local gui = Instance.new("BillboardGui")
    gui.Name = "ESP"
    gui.AlwaysOnTop = true
    gui.Size = size
    gui.StudsOffset = offset
    gui.Adornee = adornee
    gui.Parent = Folder
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextStrokeTransparency = 0.4
    label.Parent = gui
    return gui, label
end

local function updateEnemies(origin)
    for m in pairs(Enemies) do
        local hum = m.Parent and m:FindFirstChildOfClass("Humanoid")
        local ad = hum and getAdornee(m)
        if not m.Parent or not m:IsDescendantOf(workspace) then
            Enemies[m] = nil
            destroyEnemyVis(m)
        elseif not Cfg.Enemy or not ad or hum.Health <= 0
            or (ad.Position - origin).Magnitude > Cfg.EnemyMax then
            destroyEnemyVis(m)
        else
            local v = EnemyVis[m]
            if not v then
                local gui, label = makeBillboard(ad, UDim2.fromOffset(200, 24), Vector3.new(0, 3.2, 0))
                gui.MaxDistance = math.huge
                label.TextSize = 14
                label.TextColor3 = Color3.new(1, 1, 1)
                v = { gui = gui, label = label, ad = ad, name = "" }
                if HLCount < HL_LIMIT then
                    local hl = Instance.new("Highlight")
                    hl.Adornee = m
                    hl.FillTransparency = 0.3
                    hl.OutlineTransparency = 0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = Folder
                    v.hl = hl
                    HLCount += 1
                end
                EnemyVis[m] = v
            elseif v.ad ~= ad then
                v.ad = ad
                v.gui.Adornee = ad
            end
            local txt = tostring(m:GetAttribute("DisplayName") or m.Name)
            if v.name ~= txt then v.name = txt v.label.Text = txt end
        end
    end
end

-- Cầu vồng 7 màu: 1 vòng Heartbeat nhẹ, chỉ đổi màu
table.insert(Conns, RunService.Heartbeat:Connect(function()
    local c = Color3.fromHSV((tick() * 0.35) % 1, 1, 1)
    for _, v in pairs(EnemyVis) do
        if v.hl then v.hl.FillColor = c v.hl.OutlineColor = c end
        v.label.TextColor3 = c
    end
end))

----------------------------------------------------------------------
-- ESP vật phẩm: chữ nhỏ, chỉ trong tầm, cập nhật thưa
----------------------------------------------------------------------
local function destroyItemVis(t)
    local v = ItemVis[t]
    if v then v.gui:Destroy() ItemVis[t] = nil end
end

local function itemName(t, src)
    if typeof(src) == "Instance" and src:IsA("ProximityPrompt") and src.ObjectText ~= "" then
        return src.ObjectText
    end
    return t.Name
end

local function blacklisted(t, src)
    local hay = t.Name:lower()
    if typeof(src) == "Instance" and src:IsA("ProximityPrompt") then
        hay = hay .. " " .. src.ActionText:lower() .. " " .. src.ObjectText:lower()
    end
    for _, k in ipairs(BLACKLIST) do
        if hay:find(k, 1, true) then return true end
    end
    return false
end

local function updateItems(origin)
    for t, src in pairs(Items) do
        if not t.Parent or not t:IsDescendantOf(workspace) then
            Items[t] = nil
            destroyItemVis(t)
        elseif not Cfg.Item then
            destroyItemVis(t)
        else
            local ad = getAdornee(t)
            local dist = ad and (ad.Position - origin).Magnitude
            if not ad or dist > Cfg.ItemMax or blacklisted(t, src) then
                destroyItemVis(t)
            else
                local v = ItemVis[t]
                if not v then
                    local gui, label = makeBillboard(ad, UDim2.fromOffset(110, 14), Vector3.new(0, 1.5, 0))
                    gui.MaxDistance = Cfg.ItemMax
                    label.TextSize = Cfg.ItemText
                    label.TextColor3 = Color3.fromRGB(120, 255, 170)
                    v = { gui = gui, label = label, ad = ad, shown = -1, name = itemName(t, src) }
                    ItemVis[t] = v
                elseif v.ad ~= ad then
                    v.ad = ad
                    v.gui.Adornee = ad
                end
                local d5 = math.floor(dist / 5) * 5   -- làm tròn 5 stud để đỡ đổi chữ liên tục
                if v.shown ~= d5 then
                    v.shown = d5
                    v.label.Text = v.name .. " " .. d5 .. "m"
                end
            end
        end
    end
end

task.spawn(function()
    local tickN = 0
    while not Unloaded do
        task.wait(0.25)
        tickN += 1
        pcall(function()
            local root = getRoot()
            local origin = root and root.Position
                or (workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position) or Vector3.zero
            updateEnemies(origin)
            if tickN % 3 == 0 then updateItems(origin) end   -- vật phẩm ~0.75s/lần
        end)
    end
end)

----------------------------------------------------------------------
-- Độ sáng / sương mù / đèn đỏ
----------------------------------------------------------------------
local LightOrig, FogOrig = nil, nil
local AtmoOrig, TintOrig = {}, {}

local function lift(orig, v)
    return Color3.fromRGB(math.max(orig.R * 255, v), math.max(orig.G * 255, v), math.max(orig.B * 255, v))
end

local function applyBrightness()
    local p = LEVELS[Cfg.Level]
    if not p then
        if LightOrig then
            Lighting.Brightness = LightOrig.Brightness
            Lighting.Ambient = LightOrig.Ambient
            Lighting.OutdoorAmbient = LightOrig.Outdoor
            Lighting.ExposureCompensation = LightOrig.Exposure
            LightOrig = nil
        end
        return
    end
    if not LightOrig then
        LightOrig = { Brightness = Lighting.Brightness, Ambient = Lighting.Ambient,
            Outdoor = Lighting.OutdoorAmbient, Exposure = Lighting.ExposureCompensation }
    end
    Lighting.Brightness = math.max(LightOrig.Brightness, p.Brightness)
    Lighting.Ambient = lift(LightOrig.Ambient, p.Ambient)
    Lighting.OutdoorAmbient = lift(LightOrig.Outdoor, p.Ambient + 10)
    Lighting.ExposureCompensation = math.max(LightOrig.Exposure, p.Exposure)
end

local function applyFog()
    if Cfg.NoFog then
        if not FogOrig then FogOrig = { s = Lighting.FogStart, e = Lighting.FogEnd } end
        Lighting.FogStart = 1e6
        Lighting.FogEnd = 1e6
        for _, a in ipairs(Lighting:GetChildren()) do
            if a:IsA("Atmosphere") then
                if not AtmoOrig[a] then AtmoOrig[a] = { a.Density, a.Haze, a.Offset } end
                a.Density, a.Haze, a.Offset = 0, 0, 0
            end
        end
    else
        if FogOrig then Lighting.FogStart, Lighting.FogEnd = FogOrig.s, FogOrig.e FogOrig = nil end
        for a, o in pairs(AtmoOrig) do
            if a.Parent then a.Density, a.Haze, a.Offset = o[1], o[2], o[3] end
            AtmoOrig[a] = nil
        end
    end
end

local function applyNoRed()
    -- Hiệu ứng màu đỏ phủ màn hình (ColorCorrection) trong Lighting + Camera
    local holders = { Lighting, workspace.CurrentCamera }
    for _, h in ipairs(holders) do
        if h then
            for _, e in ipairs(h:GetChildren()) do
                if e:IsA("ColorCorrectionEffect") then
                    if Cfg.NoRed and e.TintColor.R > e.TintColor.G + 0.15
                        and e.TintColor.R > e.TintColor.B + 0.15 then
                        TintOrig[e] = TintOrig[e] or e.TintColor
                        e.TintColor = Color3.new(1, 1, 1)
                        e.Saturation = math.max(e.Saturation, 0)
                    end
                end
            end
        end
    end
    -- Đèn đỏ trong thế giới
    for l, was in pairs(RedLights) do
        if not l.Parent then
            RedLights[l] = nil
        elseif Cfg.NoRed then
            if l.Enabled then l.Enabled = false end
        else
            l.Enabled = was
        end
    end
    if not Cfg.NoRed then
        for e, c in pairs(TintOrig) do
            if e.Parent then e.TintColor = c end
            TintOrig[e] = nil
        end
    end
end

table.insert(Conns, RunService.RenderStepped:Connect(function()
    if Unloaded then return end
    pcall(applyBrightness)   -- ghi đè mỗi frame vì game đổi ánh sáng khi có sự kiện
    pcall(applyFog)
    pcall(applyNoRed)
end))

----------------------------------------------------------------------
-- Gỡ
----------------------------------------------------------------------
local ToggleGui

local function notify(text)
    pcall(function()
        OrionLib:MakeNotification({ Name = "MorrowMart LITE", Content = text, Image = "rbxassetid://4483345998", Time = 4 })
    end)
end

local function unload()
    if Unloaded then return end
    Unloaded = true
    Cfg.Level, Cfg.NoFog, Cfg.NoRed = "Tắt", false, false
    pcall(applyBrightness) pcall(applyFog) pcall(applyNoRed)
    if ToggleGui then pcall(function() ToggleGui:Destroy() end) end
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() Folder:Destroy() end)
    pcall(function() OrionLib:Destroy() end)
    if getgenv then getgenv().MM_LITE_UNLOAD = nil end
end
if getgenv then getgenv().MM_LITE_UNLOAD = unload end

----------------------------------------------------------------------
-- Giao diện Orion
----------------------------------------------------------------------
local Window = OrionLib:MakeWindow({
    Name = "MorrowMart LITE",
    HidePremium = false,
    SaveConfig = false,
    IntroEnabled = false,
})

local ICON = "rbxassetid://4483345998"
local TabESP   = Window:MakeTab({ Name = "ESP",      Icon = ICON, PremiumOnly = false })
local TabLight = Window:MakeTab({ Name = "Ánh sáng", Icon = ICON, PremiumOnly = false })

TabESP:AddToggle({ Name = "ESP kẻ thù (chams 7 màu + tên)", Default = Cfg.Enemy, Callback = function(v) Cfg.Enemy = v end })
TabESP:AddToggle({ Name = "ESP vật phẩm (chữ nhỏ)", Default = Cfg.Item, Callback = function(v) Cfg.Item = v end })

TabLight:AddDropdown({ Name = "Mức sáng", Default = "Tắt", Options = { "Tắt", "Thấp", "Vừa", "Cao" },
    Callback = function(v) Cfg.Level = v end })
TabLight:AddToggle({ Name = "Xoá sương mù", Default = Cfg.NoFog, Callback = function(v) Cfg.NoFog = v end })
TabLight:AddToggle({ Name = "Xoá đèn đỏ sự kiện", Default = Cfg.NoRed, Callback = function(v) Cfg.NoRed = v end })
TabLight:AddButton({ Name = "Gỡ script", Callback = unload })

notify("Đã tải xong.")
OrionLib:Init()

----------------------------------------------------------------------
-- Nút AVATAR có viền (hiện khi menu bị ẩn, bấm để mở lại, kéo để di chuyển)
----------------------------------------------------------------------
task.spawn(function()
    local TweenService     = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")

    -- tìm ScreenGui của Orion
    local orionGui
    for _ = 1, 100 do
        if Unloaded then return end
        for _, root in ipairs({ getContainer(), CoreGui }) do
            local named = root:FindFirstChild("Orion")
            if named and named:IsA("ScreenGui") then orionGui = named break end
            for _, g in ipairs(root:GetChildren()) do
                if g:IsA("ScreenGui") and not guiBefore[g] and g.Name ~= "MM_AvatarToggle" then
                    orionGui = g
                    break
                end
            end
            if orionGui then break end
        end
        if orionGui then break end
        task.wait(0.1)
    end
    if not orionGui then return end

    -- cửa sổ chính = Frame lớn nhất đang hiện
    local mainWindow
    for _ = 1, 300 do
        if Unloaded then return end
        local bestArea = 0
        for _, child in ipairs(orionGui:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                local sz = child.AbsoluteSize
                if sz.X > 250 and sz.Y > 150 and sz.X * sz.Y > bestArea then
                    bestArea = sz.X * sz.Y
                    mainWindow = child
                end
            end
        end
        if mainWindow then break end
        task.wait(0.1)
    end
    if not mainWindow then return end

    -- ===== Menu window: move (title), resize (bottom-right grip), auto-fit =====
    local okWin, errWin = pcall(function()
        local GuiService = game:GetService("GuiService")

        local function clamp(v, lo, hi)
            if lo > hi then return lo end
            return math.max(lo, math.min(hi, v))
        end

        -- Generic drag helper built on real GuiButtons (same input path as the toggle button).
        local function bind(handle, onStart, onMove)
            local dragging, dragInput, startPos = false, nil, nil
            handle.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, dragInput, startPos = true, input, input.Position
                    onStart()
                    input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            dragging = false
                        end
                    end)
                end
            end)
            UserInputService.InputChanged:Connect(function(input)
                if dragging and (input == dragInput
                    or input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch) then
                    onMove(input.Position - startPos)
                end
            end)
        end

        -- Put the window's top-left corner at an absolute screen position
        -- (scale-based, so it ignores any UIScale used by the menu).
        local function placeAt(x, y, w, h)
            local par = mainWindow.Parent
            local po, ps = par.AbsolutePosition, par.AbsoluteSize
            local anchor = mainWindow.AnchorPoint
            mainWindow.Position = UDim2.new(
                (x + anchor.X * w - po.X) / ps.X, 0,
                (y + anchor.Y * h - po.Y) / ps.Y, 0
            )
        end

        -- One uniform scale for the whole menu (text, buttons, everything): used for fit + resize.
        local fit = mainWindow:FindFirstChildOfClass("UIScale")
        if not fit then
            fit = Instance.new("UIScale")
            fit.Name = "MMFit"
            fit.Scale = 1
            fit.Parent = mainWindow
        end
        local kOrig = fit.Scale
        local U = mainWindow.AbsoluteSize / fit.Scale -- window size at scale 1 (refreshed after the intro)

        -- ---- MOVE: handle right on the title ("MorrowMart PRO"); min / close stay clickable ----
        local mover = Instance.new("TextButton")
        mover.Name = "MMMove"
        mover.BackgroundTransparency = 1
        mover.Text = ""
        mover.AutoButtonColor = false
        mover.Active = true
        mover.Position = UDim2.fromOffset(0, 0)
        mover.Size = UDim2.new(0.5, 0, 0, 52)
        mover.ZIndex = 100
        mover.Parent = mainWindow

        local function moveBy(startAbs, delta)
            local par = mainWindow.Parent
            local po, ps = par.AbsolutePosition, par.AbsoluteSize
            local ws = mainWindow.AbsoluteSize
            -- keep part of the title on screen so the window can always be dragged back
            local x = clamp(startAbs.X + delta.X, po.X - ws.X + 140, po.X + ps.X - 140)
            local y = clamp(startAbs.Y + delta.Y, po.Y, po.Y + ps.Y - 90)
            placeAt(x, y, ws.X, ws.Y)
        end

        local mAbs
        bind(mover, function()
            mAbs = mainWindow.AbsolutePosition
        end, function(delta)
            moveBy(mAbs, delta)
        end)

        -- Fallback: if this executor never delivers touches to buttons inside Orion,
        -- also listen globally on the title area (both paths give the same result).
        local gActive, gInput, gStart, gAbs = false, nil, nil, nil
        UserInputService.InputBegan:Connect(function(input)
            if gActive or not mainWindow.Visible then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then return end
            local ap, ws = mainWindow.AbsolutePosition, mainWindow.AbsoluteSize
            local topH = 52 * (ws.X / math.max(U.X, 1))
            local inset = GuiService:GetGuiInset().Y
            local rx = input.Position.X - ap.X
            for _, py in ipairs({ input.Position.Y, input.Position.Y - inset }) do
                local ry = py - ap.Y
                if rx >= 0 and rx <= ws.X * 0.5 and ry >= 0 and ry <= topH then
                    gActive, gInput, gStart, gAbs = true, input, input.Position, ap
                    break
                end
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if gActive and (input == gInput
                or input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch) then
                moveBy(gAbs, input.Position - gStart)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if gActive and (input == gInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
                gActive, gInput = false, nil
            end
        end)

        -- ---- RESIZE: grip in the bottom-right corner (scales the whole menu) ----
        local grip = Instance.new("TextButton")
        grip.Name = "MMResize"
        grip.AnchorPoint = Vector2.new(1, 1)
        grip.Position = UDim2.new(1, -2, 1, -2)
        grip.Size = UDim2.fromOffset(32, 32)
        grip.BackgroundTransparency = 1
        grip.Text = ""
        grip.AutoButtonColor = false
        grip.Active = true
        grip.ZIndex = 100
        grip.Parent = mainWindow

        for i = 0, 2 do
            for j = 0, 2 - i do
                local dot = Instance.new("Frame")
                dot.AnchorPoint = Vector2.new(1, 1)
                dot.Position = UDim2.new(1, -(5 + i * 6), 1, -(5 + j * 6))
                dot.Size = UDim2.fromOffset(3, 3)
                dot.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
                dot.BorderSizePixel = 0
                dot.ZIndex = 101
                dot.Parent = grip
                Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
            end
        end

        -- the grip belongs to the full-size menu only (hide it while Orion has it minimised)
        local function syncGrip()
            grip.Visible = mainWindow.Size.Y.Offset > 100
        end
        syncGrip()
        mainWindow:GetPropertyChangedSignal("Size"):Connect(syncGrip)

        local rK, rStart, rTL
        bind(grip, function()
            rK, rStart, rTL = fit.Scale, mainWindow.AbsoluteSize, mainWindow.AbsolutePosition
        end, function(delta)
            local par = mainWindow.Parent
            local po, ps = par.AbsolutePosition, par.AbsoluteSize
            local grow = 1 + (delta.X + delta.Y) / (rStart.X + rStart.Y)
            local maxK = math.min(
                kOrig * 1.4,
                rK * (po.X + ps.X - rTL.X) / rStart.X, -- stay inside the screen
                rK * (po.Y + ps.Y - rTL.Y) / rStart.Y
            )
            local k = clamp(rK * grow, kOrig * 0.4, maxK)
            fit.Scale = k
            placeAt(rTL.X, rTL.Y, U.X * k, U.Y * k) -- top-left corner stays put
        end)

        -- ---- AUTO-FIT: make the menu compact and centred (room above AND below, so it can be dragged) ----
        task.spawn(function()
            task.wait(0.5) -- let Orion finish its opening animation
            local par = mainWindow.Parent
            local po, ps = par.AbsolutePosition, par.AbsoluteSize
            local ws = mainWindow.AbsoluteSize
            U = ws / fit.Scale
            local f = math.min(1, 0.74 * ps.Y / ws.Y, 0.92 * ps.X / ws.X)
            local k = fit.Scale * f
            fit.Scale = k
            local w, h = U.X * k, U.Y * k
            placeAt(po.X + (ps.X - w) / 2, po.Y + (ps.Y - h) / 2, w, h)
        end)
    end)
    -- visible confirmation that THIS version is the one running (and why, if the tools failed)
    pcall(notify, okWin and "Kéo tiêu đề để di chuyển menu, kéo góc dưới bên phải để thu/phóng."
        or ("Lỗi công cụ cửa sổ: " .. tostring(errWin)))

    local gui = Instance.new("ScreenGui")
    gui.Name = "MM_AvatarToggle"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = getContainer()
    ToggleGui = gui

    local BASE_POS = UDim2.new(0, 12, 0.5, 0)
    local homePos = BASE_POS

    local pill = Instance.new("Frame")
    pill.Name = "Pill"
    pill.AnchorPoint = Vector2.new(0, 0.5)
    pill.Position = BASE_POS
    pill.Size = UDim2.fromOffset(44, 44)
    pill.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    pill.BackgroundTransparency = 1
    pill.Visible = false
    pill.Parent = gui
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local scale = Instance.new("UIScale", pill)
    scale.Scale = 1

    -- viền đen mỏng (giống PetaPeta)
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(0, 0, 0)
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = pill

    -- tải ảnh: URL (cần writefile + getcustomasset) -> asset ID -> fallback
    local function loadImage(url, assetId, fileName, fallback)
        if url ~= "" and writefile and getcustomasset then
            local ok, asset = pcall(function()
                local data = game:HttpGet(url)
                if makefolder then pcall(makefolder, "LocustLite") end
                writefile("LocustLite/" .. fileName, data)
                return getcustomasset("LocustLite/" .. fileName)
            end)
            if ok and asset then return asset end
        end
        if assetId ~= "" then return assetId end
        return fallback
    end

    local function headshot()
        local ok, img = pcall(function()
            return (Players:GetUserThumbnailAsync(LocalPlayer.UserId,
                Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150))
        end)
        return ok and img or "rbxassetid://6031097225"
    end

    local avatarImage = loadImage(AVATAR_IMAGE_URL, AVATAR_ASSET_ID, "avatar.png", nil) or headshot()
    local borderImage = loadImage(BORDER_IMAGE_URL, BORDER_ASSET_ID, "border.png", nil)
    local useBorder = borderImage ~= nil

    local icon = Instance.new("ImageLabel")
    icon.Name = "Avatar"
    icon.BackgroundTransparency = 1
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.new(1, -6, 1, -6)
    icon.Image = avatarImage
    icon.ScaleType = Enum.ScaleType.Crop
    icon.ImageTransparency = 1
    icon.Parent = pill
    Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

    -- ảnh viền phủ lên trên avatar
    local border = Instance.new("ImageLabel")
    border.Name = "Border"
    border.BackgroundTransparency = 1
    border.AnchorPoint = Vector2.new(0.5, 0.5)
    border.Position = UDim2.fromScale(0.5, 0.5)
    border.Size = UDim2.new(1, BORDER_EXTRA, 1, BORDER_EXTRA)
    border.ScaleType = Enum.ScaleType.Fit
    border.ImageTransparency = 1
    border.ZIndex = 3
    border.Visible = useBorder
    if useBorder then border.Image = borderImage end
    border.Parent = pill

    local hit = Instance.new("TextButton")
    hit.BackgroundTransparency = 1
    hit.Size = UDim2.fromScale(1, 1)
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.ZIndex = 5
    hit.Parent = pill

    local info = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local small = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local function tw(obj, props, ti)
        TweenService:Create(obj, ti or info, props):Play()
    end

    local shown, token = false, 0
    local function setShown(on)
        shown = on
        token += 1
        local my = token
        if on then
            pill.Position = homePos - UDim2.fromOffset(18, 0)
            pill.Visible = true
            tw(pill, { Position = homePos, BackgroundTransparency = 0.15 })
            tw(stroke, { Transparency = useBorder and 1 or 0 })
            tw(icon, { ImageTransparency = 0 })
            tw(border, { ImageTransparency = 0 })
        else
            tw(pill, { BackgroundTransparency = 1 })
            tw(stroke, { Transparency = 1 })
            tw(icon, { ImageTransparency = 1 })
            tw(border, { ImageTransparency = 1 })
            task.delay(0.4, function()
                if token == my then pill.Visible = false end
            end)
        end
    end

    hit.MouseEnter:Connect(function()
        tw(scale, { Scale = 1.06 }, small)
        tw(pill, { BackgroundTransparency = 0.05 }, small)
    end)
    hit.MouseLeave:Connect(function()
        tw(scale, { Scale = 1 }, small)
        tw(pill, { BackgroundTransparency = 0.15 }, small)
    end)

    -- kéo thả + bấm để mở menu
    local dragging, moved, dragStart, startPos = false, false, nil, nil
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            dragStart, startPos = input.Position, pill.Position
            tw(scale, { Scale = 0.94 }, small)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    tw(scale, { Scale = 1 }, small)
                    if not moved then mainWindow.Visible = true end
                end
            end)
        end
    end)

    table.insert(Conns, UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if delta.Magnitude > 6 then moved = true end
            if moved then
                pill.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                homePos = pill.Position
            end
        end
    end))

    -- đồng bộ với trạng thái cửa sổ Orion
    while gui.Parent and not Unloaded do
        if not mainWindow.Parent then
            gui:Destroy()
            break
        end
        local wantShow = (mainWindow.Visible == false)
        if wantShow ~= shown then setShown(wantShow) end
        task.wait(0.1)
    end
end)

