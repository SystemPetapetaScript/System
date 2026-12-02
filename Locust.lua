--[[
    MorrowMart PRO v2.3  |  ESP thông minh + TP an toàn + Nhặt đồ + Né đạn + Độ sáng + Tốc độ + ANTI CHẠY NHANH
    Giao diện: OrionLib (SystemPetapetaScript)

    Dữ liệu từ file bạn gửi:
      mobs.json  -> ConeZone (tốc độ ~40), The Locust (~33), Restocker (~23), SovietSoldier, Babadook, Sunman...
      items.json -> ShoppingHUD.GroceryList.Items (Item1..8, Extra1..3: Name / Qty / Box.Tick)
      rooms.json -> DRY STOCK ROOM, STAFF BREAK ROOM (phòng kín), TRAINING ROOM, PLANT ROOM

    LƯU Ý: tên súng / đạn / ớt trong game chưa có trong file nên script đoán theo từ khóa
    (sniper, rifle, soldier, bullet, projectile, chili, pepper, ớt...). Nếu game đặt tên khác
    thì sửa các bảng từ khóa ở đầu file.
]]

----------------------------------------------------------------------
-- Tải giao diện + dịch vụ
----------------------------------------------------------------------
-- Avatar nút mở menu (hiện khi menu bị ẩn). Để trống URL/ID thì dùng ảnh đại diện Roblox của bạn.
local AVATAR_IMAGE_URL = "https://raw.githubusercontent.com/devthleiuem/System/refs/heads/main/pic.jpg"
local AVATAR_ASSET_ID  = ""
local BORDER_IMAGE_URL = "https://raw.githubusercontent.com/devthleiuem/System/refs/heads/main/angry.png"   -- ảnh viền PNG trong suốt (khung avatar), để trống = viền mặc định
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

if getgenv and getgenv().MM_ESP_UNLOAD then
    pcall(getgenv().MM_ESP_UNLOAD)
end

----------------------------------------------------------------------
-- Cấu hình + từ khóa
----------------------------------------------------------------------
local Cfg = {
    Mob     = { Enabled = false, Color = Color3.fromRGB(255, 60, 60),  Max = 2000, Glow = true, Dist = true, Health = true },
    Soldier = { Enabled = false, Color = Color3.fromRGB(255, 140, 0),  Max = 1500, Glow = true, Dist = true, Health = true },
    NPC     = { Enabled = false, Color = Color3.fromRGB(80, 170, 255), Max = 1000, Glow = true, Dist = true, Health = true },
    Item    = { Enabled = false, Color = Color3.fromRGB(190, 190, 190), Max = 300, Glow = true, Dist = true,
                Mode = "Danh sách mua", HideDone = false, ChiliFirst = true },
    Room    = { Enabled = false, Color = Color3.fromRGB(255, 210, 70), Max = 5000, Dist = true },
    TextSize = 14,

    Safe    = { Enabled = false, Radius = 70, ReturnBack = true, TpSpeed = 140, Points = {} },
    Collect = { Enabled = false, Extras = true },
    Dodge   = { Enabled = false, Projectile = true, Strafe = true },
    Light   = { Enabled = false, Level = "Vừa" },
    Speed   = { Enabled = false, Mult = 1.3, AutoChili = true },
    Guard   = { Enabled = false, Tol = 1.15, ChiliTime = 10, Rubber = true },
}

local MOB_NAMES = {
    ["babadook"] = true, ["conezone"] = true, ["restocker"] = true,
    ["sunman"] = true, ["the locust"] = true, ["littlegirl"] = true,
}

local BLACKLIST  = { "door", "elevator", "button", "lever", "switch", "register", "checkout", "exit", "gate", "vent" }
local CHILI_KEYS = { "chili", "chilli", "pepper", "jalapeno", "cayenne", "spicy", "ớt" }
local PROJ_KEYS  = { "bullet", "projectile", "tracer", "shot", "round", "dart", "arrow", "pellet", "missile" }

local ROOMS = {
    { name = "DRY STOCK ROOM",   enclosed = true, path = { "MorrowMart", "08_Spatial_Rebuild", "03_Enclosed_Staff_Rooms", "DRY STOCK ROOM" },   fallback = Vector3.new(-256, 10.8, 546.7) },
    { name = "STAFF BREAK ROOM", enclosed = true, path = { "MorrowMart", "08_Spatial_Rebuild", "03_Enclosed_Staff_Rooms", "STAFF BREAK ROOM" }, fallback = Vector3.new(-480, 6.8, 546.7) },
    { name = "TRAINING ROOM",    path = { "MorrowMart", "10_Employee_Interiors", "04 TRAINING ROOM" } },
    { name = "PLANT ROOM",       path = { "MorrowMart", "10_Employee_Interiors", "09 PLANT ROOM" } },
}

----------------------------------------------------------------------
-- Container + trạng thái
----------------------------------------------------------------------
local function getContainer()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    if pcall(function() return CoreGui.Name end) then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local Folder = Instance.new("Folder")
Folder.Name = "MM_PRO"
Folder.Parent = getContainer()

local Found    = { Char = {}, Item = {} }
local ItemMeta = {}
local Visuals  = {}
local RoomVis  = {}
local Proj     = {}
local RoleCache = {}
local Conns    = {}
local HLCount, HL_LIMIT = 0, 28
local Unloaded = false

local State = {
    Threats = {}, Wanted = {}, Picks = {}, Attempts = {}, GiveUp = {}, Cool = {},
    Busy = false, Mode = "Rảnh", Home = nil, ClearSince = nil,
    FleeCD = 0, ChiliCD = 0, DodgeCD = 0, StrafeNext = 0, StrafeSign = 1, Grace = 0,
}

local function notify(text)
    pcall(function()
        OrionLib:MakeNotification({ Name = "MorrowMart PRO", Content = text, Image = "rbxassetid://4483345998", Time = 4 })
    end)
end

----------------------------------------------------------------------
-- Tiện ích chung
----------------------------------------------------------------------
local function round(x) return math.floor(x + 0.5) end

local function norm(s)
    local r = tostring(s or ""):lower():gsub("[^%w]", "")
    return r
end

local function getRoot()
    local c = LocalPlayer.Character
    if not c then return nil, nil end
    return c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

local function getAdornee(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        return inst.PrimaryPart
            or inst:FindFirstChild("HumanoidRootPart")
            or inst:FindFirstChild("Head")
            or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    if inst:IsA("Tool") then
        return inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function segDist(p, a, b)
    local ab = b - a
    local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
    return (a + ab * t - p).Magnitude
end

local function hasLOS(fromPos, toPos, ignore)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignore
    return workspace:Raycast(fromPos, toPos - fromPos, params) == nil
end

local function groundAt(pos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LocalPlayer.Character }
    local r = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -100, 0), params)
    if r then return r.Position + Vector3.new(0, 3.2, 0) end
    return pos
end

----------------------------------------------------------------------
-- Phân loại: quái / lính / NPC
----------------------------------------------------------------------
local function soldierRole(model)
    local c = RoleCache[model]
    if c and (c.role or os.clock() - c.t < 6) then return c.role end

    local role = nil
    local s = (model.Name .. " " .. tostring(model:GetAttribute("DisplayName") or "") .. " "
        .. tostring(model:GetAttribute("Role") or "")):lower()
    if s:find("sniper") or s:find("marksman") then
        role = "Lính tỉa"
    elseif s:find("rifle") then
        role = "Lính súng trường"
    elseif s:find("soldier") or s:find("gunner") or s:find("shooter") then
        role = "Lính"
    end

    if not role then
        local n = 0
        for _, d in ipairs(model:GetDescendants()) do
            n += 1
            if n > 400 then break end
            if d:IsA("Tool") or d:IsA("BasePart") or d:IsA("Model") then
                local dn = d.Name:lower()
                if dn:find("sniper") then
                    role = "Lính tỉa"
                    break
                elseif dn:find("rifle") then
                    role = "Lính súng trường"
                    break
                elseif dn:find("gun") or dn:find("muzzle") or dn:find("firearm") then
                    role = "Lính (có súng)"
                    break
                end
            end
        end
    end

    RoleCache[model] = { role = role, t = os.clock() }
    return role
end

local function isMob(model)
    if MOB_NAMES[model.Name:lower()] then return true end
    if model:GetAttribute("MonsterId") ~= nil then return true end
    local mf = workspace:FindFirstChild("Monsters")
    if mf and model:IsDescendantOf(mf) then return true end
    return false
end

local function kindOf(model)
    local role = soldierRole(model)
    if role then return "Soldier", role end
    if isMob(model) then return "Mob", nil end
    return "NPC", nil
end

----------------------------------------------------------------------
-- Hiển thị (Highlight + Billboard)
----------------------------------------------------------------------
local function destroyVisual(inst)
    local v = Visuals[inst]
    if not v then return end
    if v.hl then
        v.hl:Destroy()
        HLCount = math.max(0, HLCount - 1)
    end
    if v.gui then v.gui:Destroy() end
    Visuals[inst] = nil
end

local function clearKind(kind)
    for inst, v in pairs(Visuals) do
        if v.kind == kind then destroyVisual(inst) end
    end
end

local function clearAll()
    for inst in pairs(Visuals) do destroyVisual(inst) end
    for name, rv in pairs(RoomVis) do
        if rv.gui then rv.gui:Destroy() end
        if rv.anchor then rv.anchor:Destroy() end
        RoomVis[name] = nil
    end
end

local function makeLabelGui(adornee, color)
    local gui = Instance.new("BillboardGui")
    gui.Name = "ESP"
    gui.AlwaysOnTop = true
    gui.Size = UDim2.fromOffset(240, 70)
    gui.StudsOffset = Vector3.new(0, 2.5, 0)
    gui.MaxDistance = math.huge
    gui.Adornee = adornee
    gui.Parent = Folder

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = Cfg.TextSize
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.3
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.Parent = gui
    return gui, label
end

local function render(inst, kind, adornee, text, glow, color)
    local conf = Cfg[kind]
    color = color or conf.Color
    local v = Visuals[inst]

    if v and v.kind ~= kind then
        destroyVisual(inst)
        v = nil
    end

    if not v then
        local gui, label = makeLabelGui(adornee, color)
        v = { kind = kind, gui = gui, label = label, adornee = adornee, color = color }
        if glow and HLCount < HL_LIMIT then
            local hl = Instance.new("Highlight")
            hl.Adornee = inst
            hl.FillColor = color
            hl.OutlineColor = color
            hl.FillTransparency = 0.75
            hl.OutlineTransparency = 0
            if kind == "Mob" then hl.FillTransparency = 0.25 end
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = Folder
            v.hl = hl
            HLCount += 1
        end
        Visuals[inst] = v
    else
        if v.adornee ~= adornee then
            v.adornee = adornee
            v.gui.Adornee = adornee
        end
        if v.color ~= color then
            v.color = color
            v.label.TextColor3 = color
            if v.hl and kind ~= "Mob" then -- quái: màu 7 sắc do vòng lặp cầu vồng lo
                v.hl.FillColor = color
                v.hl.OutlineColor = color
            end
        end
    end

    v.label.Text = text
end

----------------------------------------------------------------------
-- Danh sách mua hàng (ShoppingHUD.GroceryList)
----------------------------------------------------------------------
local function parseQty(text)
    text = tostring(text or "")
    local have, need = text:match("(%d+)%s*/%s*(%d+)")
    if have then return tonumber(need), tonumber(have) end
    local n = text:match("(%d+)")
    if n then return tonumber(n), 0 end
    return 1, 0
end

local function cleanName(raw)
    local s = tostring(raw)
    s = s:gsub("[xX]%s*%d+", "")
    s = s:gsub("%d+%s*[xX]", "")
    s = s:gsub("%d+", "")
    return s
end

local function readGroceryList()
    local out = {}
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("ShoppingHUD")
    local list = hud and hud:FindFirstChild("GroceryList")
    local items = list and list:FindFirstChild("Items")
    if not items then return out end

    for _, f in ipairs(items:GetChildren()) do
        local isItem = f.Name:match("^Item%d+$") ~= nil
        local isExtra = f.Name:match("^Extra%d+$") ~= nil
        if f:IsA("Frame") and (isItem or isExtra) and f.Visible then
            local nameLabel = f:FindFirstChild("Name")
            if nameLabel and nameLabel:IsA("TextLabel") and nameLabel.Text ~= "" then
                local qtyLabel = f:FindFirstChild("Qty")
                local need, have = parseQty(qtyLabel and qtyLabel:IsA("TextLabel") and qtyLabel.Text or nameLabel.Text)
                local key = norm(cleanName(nameLabel.Text))

                local tickDone = false
                local box = f:FindFirstChild("Box")
                local tick = box and box:FindFirstChild("Tick")
                if tick and tick:IsA("ImageLabel") and tick.Visible and tick.ImageTransparency < 0.9 then
                    tickDone = true
                end

                local done = tickDone or have >= need
                    or (State.Picks[key] or 0) >= need
                    or State.GiveUp[key] == true

                table.insert(out, {
                    key = key, raw = nameLabel.Text, need = need, have = have,
                    done = done, extra = isExtra,
                })
            end
        end
    end
    return out
end

local function matchChiliText(strings)
    for _, s in ipairs(strings) do
        local low = tostring(s):lower()
        local n = norm(s)
        for _, k in ipairs(CHILI_KEYS) do
            if low:find(k, 1, true) or n:find(k, 1, true) then return true end
        end
    end
    return false
end

local function itemMeta(target, src)
    local m = ItemMeta[target]
    if m then return m end

    local texts = { target.Name }
    if typeof(src) == "Instance" then
        if src.Parent and src.Parent ~= target then table.insert(texts, src.Parent.Name) end
        if src:IsA("ProximityPrompt") and src.ObjectText ~= "" then table.insert(texts, src.ObjectText) end
    end
    local norms = {}
    for _, t in ipairs(texts) do table.insert(norms, norm(t)) end

    local hay = target.Name:lower()
    if typeof(src) == "Instance" and src:IsA("ProximityPrompt") then
        hay = hay .. " " .. src.ActionText:lower() .. " " .. src.ObjectText:lower()
    end
    local black = false
    for _, k in ipairs(BLACKLIST) do
        if hay:find(k, 1, true) then black = true break end
    end

    local display = target.Name
    if typeof(src) == "Instance" and src:IsA("ProximityPrompt") and src.ObjectText ~= "" then
        display = src.ObjectText
    end

    m = { texts = texts, norms = norms, chili = matchChiliText(texts), black = black, display = display }
    ItemMeta[target] = m
    return m
end

local function matchWanted(meta, includeDone)
    for _, e in ipairs(State.Wanted) do
        if includeDone or not e.done then
            local w = e.key
            if #w >= 3 then
                for _, c in ipairs(meta.norms) do
                    if #c >= 3 and (c == w
                        or c:find(w, 1, true)
                        or (#c >= 4 and w:find(c, 1, true))
                        or (w:sub(-1) == "s" and c:find(w:sub(1, -2), 1, true))) then
                        return e
                    end
                end
            end
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Quét Workspace
----------------------------------------------------------------------
local function addPickup(d)
    local p = d.Parent
    if p and p:IsA("Attachment") then p = p.Parent end
    if not p or not (p:IsA("BasePart") or p:IsA("Model")) then return end

    local target = p
    if p:IsA("BasePart") then
        local m = p:FindFirstAncestorOfClass("Model")
        if m and not m:FindFirstChildOfClass("Humanoid") then
            local ok, size = pcall(m.GetExtentsSize, m)
            if ok and size.Magnitude < 25 then target = m end
        end
    end
    if target:FindFirstChildOfClass("Humanoid") then return end
    Found.Item[target] = d
end

local function trackProj(d)
    if not d:IsA("BasePart") or d.Anchored or d.Size.Magnitude > 6 then return end
    local m = d:FindFirstAncestorOfClass("Model")
    if m and Players:GetPlayerFromCharacter(m) then return end
    local ln = d.Name:lower()
    local named = false
    for _, k in ipairs(PROJ_KEYS) do
        if ln:find(k, 1, true) then named = true break end
    end
    Proj[d] = { born = os.clock(), named = named }
end

local function classify(d)
    if d:IsA("Humanoid") then
        local model = d.Parent
        if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
            Found.Char[model] = true
        end
    elseif d:IsA("Model") then
        local par = d.Parent
        if par and par.Name == "Monsters" and par.Parent == workspace then
            Found.Char[d] = true
        end
    elseif d:IsA("Tool") then
        if not Players:GetPlayerFromCharacter(d.Parent) then Found.Item[d] = true end
    elseif d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
        addPickup(d)
    elseif d:IsA("BasePart") and Cfg.Dodge.Enabled then
        trackProj(d)
    end
end

table.insert(Conns, workspace.DescendantAdded:Connect(classify))

task.spawn(function()
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if Unloaded then return end
        pcall(classify, d)
        n += 1
        if n % 600 == 0 then task.wait() end
    end
end)

----------------------------------------------------------------------
-- Phòng
----------------------------------------------------------------------
local function roomPosition(r)
    local cur = workspace
    for _, n in ipairs(r.path) do
        cur = cur and cur:FindFirstChild(n)
    end
    if cur and cur:IsA("Model") then
        local ok, cf = pcall(cur.GetBoundingBox, cur)
        if ok then return cf.Position end
    end
    return r.fallback
end

----------------------------------------------------------------------
-- Đánh giá mối đe dọa (quái nguy hiểm + lính có tầm nhìn)
----------------------------------------------------------------------
local function threatInfo(model, kind, role, origin)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return nil end
    local ad = getAdornee(model)
    if not ad then return nil end
    local pos = ad.Position
    local dist = (pos - origin).Magnitude

    if kind == "Mob" then
        local speed = hum.WalkSpeed
        local st = tostring(model:GetAttribute("State") or ""):lower()
        local aggro = model:GetAttribute("Angry") == true or model:GetAttribute("Charging") == true
            or st:find("chas") ~= nil or st:find("hunt") ~= nil or st:find("attack") ~= nil
            or st:find("aggr") ~= nil or st:find("alert") ~= nil
        local radius = Cfg.Safe.Radius + speed * 0.8
        if aggro then
            radius = radius * 1.5
        elseif model:GetAttribute("Blind") == true then
            radius = radius * 0.6
        end
        if dist < radius then
            return { model = model, kind = kind, pos = pos, dist = dist, radius = radius,
                     speed = speed, aggro = aggro, eta = dist / math.max(speed, 1) }
        end
    else
        local range = (role == "Lính tỉa") and 400 or 180
        if dist < range and hasLOS(pos + Vector3.new(0, 2, 0), origin + Vector3.new(0, 1.5, 0), { LocalPlayer.Character, model }) then
            return { model = model, kind = kind, pos = pos, dist = dist, radius = range,
                     speed = 0, aggro = true, shooter = true, eta = 0 }
        end
    end
    return nil
end

local function threatList()
    local list = {}
    for _, t in pairs(State.Threats) do table.insert(list, t) end
    return list
end

task.spawn(function()
    while not Unloaded do
        task.wait(0.2)
        pcall(function()
            local root = getRoot()
            if not root then State.Threats = {} return end
            local origin = root.Position
            local new = {}
            for model in pairs(Found.Char) do
                if model.Parent and model:IsDescendantOf(workspace) then
                    local kind, role = kindOf(model)
                    if kind == "Mob" or kind == "Soldier" then
                        local info = threatInfo(model, kind, role, origin)
                        if info then new[model] = info end
                    end
                end
            end
            State.Threats = new
        end)
    end
end)

----------------------------------------------------------------------
-- ESP: update
----------------------------------------------------------------------
local function getOrigin()
    local root = getRoot()
    if root then return root.Position end
    local cam = workspace.CurrentCamera
    return cam and cam.CFrame.Position or Vector3.zero
end

local RED = Color3.fromRGB(255, 40, 40)

local function updateChars(origin)
    for model in pairs(Found.Char) do
        if not model.Parent or not model:IsDescendantOf(workspace) or Players:GetPlayerFromCharacter(model) then
            Found.Char[model] = nil
            RoleCache[model] = nil
            destroyVisual(model)
        else
            local kind, role = kindOf(model)
            local conf = Cfg[kind]
            local hum = model:FindFirstChildOfClass("Humanoid")
            local adornee = getAdornee(model)

            if not conf.Enabled or not adornee or (hum and hum.Health <= 0) then
                destroyVisual(model)
            else
                local dist = (adornee.Position - origin).Magnitude
                if dist > conf.Max then
                    destroyVisual(model)
                else
                    local th = State.Threats[model]
                    local name = tostring(model:GetAttribute("DisplayName") or model.Name)
                    if role then name = name .. " (" .. role .. ")" end
                    if kind == "Mob" then
                        local st = model:GetAttribute("State")
                        if st ~= nil and tostring(st) ~= "" then name = name .. " [" .. tostring(st) .. "]" end
                    end
                    local lines = { name }
                    if th then
                        if th.shooter then
                            table.insert(lines, "!! ĐANG THẤY BẠN !!")
                        else
                            table.insert(lines, string.format("!! NGUY HIỂM - ETA %.1fs !!", th.eta))
                        end
                    end
                    if conf.Health and hum and hum.MaxHealth > 0 and hum.MaxHealth < 1e5 then
                        table.insert(lines, string.format("HP %d/%d", round(hum.Health), round(hum.MaxHealth)))
                    end
                    if kind == "Mob" and hum then
                        table.insert(lines, string.format("tốc độ %d", round(hum.WalkSpeed)))
                    end
                    if conf.Dist then
                        table.insert(lines, string.format("[%dm]", round(dist)))
                    end
                    render(model, kind, adornee, table.concat(lines, "\n"), conf.Glow, th and RED or nil)
                end
            end
        end
    end
end

local GREEN = Color3.fromRGB(80, 255, 120)
local GOLD  = Color3.fromRGB(255, 200, 0)

local function updateItems(origin)
    local conf = Cfg.Item
    for target, src in pairs(Found.Item) do
        if not target.Parent or not target:IsDescendantOf(workspace) then
            Found.Item[target] = nil
            ItemMeta[target] = nil
            destroyVisual(target)
        elseif not conf.Enabled then
            destroyVisual(target)
        else
            local ad = getAdornee(target)
            if not ad then
                destroyVisual(target)
            else
                local dist = (ad.Position - origin).Magnitude
                if dist > conf.Max * 2 then
                    destroyVisual(target)
                else
                    local meta = itemMeta(target, src)
                    local entry = matchWanted(meta, not conf.HideDone)
                    local show, color, tag = false, conf.Color, nil

                    if meta.chili and conf.ChiliFirst then
                        show, color, tag = true, GOLD, "ỚT - tăng tốc"
                    elseif dist <= conf.Max then
                        if conf.Mode == "Danh sách mua" then
                            if entry then show, color, tag = true, GREEN, "cần cho nhiệm vụ" end
                        else
                            if not meta.black then
                                show = true
                                if entry then color, tag = GREEN, "cần cho nhiệm vụ" end
                            end
                        end
                    end

                    if show then
                        local text = meta.display
                        if tag then text = text .. "\n[" .. tag .. "]" end
                        if conf.Dist then text = text .. string.format("\n[%dm]", round(dist)) end
                        render(target, "Item", ad, text, conf.Glow, color)
                    else
                        destroyVisual(target)
                    end
                end
            end
        end
    end
end

local function updateRooms(origin)
    local conf = Cfg.Room
    for _, r in ipairs(ROOMS) do
        local rv = RoomVis[r.name]
        if not conf.Enabled then
            if rv then
                rv.gui:Destroy()
                rv.anchor:Destroy()
                RoomVis[r.name] = nil
            end
        else
            local pos = roomPosition(r)
            if pos and (pos - origin).Magnitude <= conf.Max then
                if not rv then
                    local anchor = Instance.new("Part")
                    anchor.Anchored = true
                    anchor.CanCollide = false
                    anchor.CanQuery = false
                    anchor.CanTouch = false
                    anchor.Transparency = 1
                    anchor.Size = Vector3.one
                    anchor.Parent = workspace.CurrentCamera
                    local gui, label = makeLabelGui(anchor, conf.Color)
                    gui.StudsOffset = Vector3.zero
                    rv = { anchor = anchor, gui = gui, label = label }
                    RoomVis[r.name] = rv
                end
                rv.anchor.Position = pos
                local text = r.name .. (r.enclosed and "\n[phòng kín - an toàn]" or "")
                if conf.Dist then text = text .. string.format("\n[%dm]", round((pos - origin).Magnitude)) end
                rv.label.Text = text
            elseif rv then
                rv.gui:Destroy()
                rv.anchor:Destroy()
                RoomVis[r.name] = nil
            end
        end
    end
end

local acc, tickN = 0, 0
table.insert(Conns, RunService.Heartbeat:Connect(function(dt)
    if Unloaded then return end
    acc += dt
    if acc < 0.1 then return end
    acc = 0
    tickN += 1

    local origin = getOrigin()
    pcall(updateChars, origin)
    pcall(updateItems, origin)
    if tickN % 5 == 0 then pcall(updateRooms, origin) end
    if tickN % 5 == 0 then
        local ok, res = pcall(readGroceryList)
        if ok then State.Wanted = res end
    end
end))

----------------------------------------------------------------------
-- Teleport mượt (chia bước, không nhảy vọt) + noclip tạm
----------------------------------------------------------------------
local function tpTo(dest, _speed, abortFn)
    -- Dịch chuyển tức thì (PivotTo) giống bản PetaPeta, không bay từ từ nữa
    local root, hum = getRoot()
    if not root or not hum or hum.Health <= 0 then return false end
    if abortFn and abortFn() then return false end
    State.Busy = true

    if hum.Sit then hum.Sit = false end
    local ok = pcall(function()
        local rot = root.CFrame - root.CFrame.Position
        LocalPlayer.Character:PivotTo(CFrame.new(dest) * rot)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)

    RunService.Heartbeat:Wait()
    State.Busy = false
    State.Grace = os.clock() + 0.7
    return ok
end

----------------------------------------------------------------------
-- Ớt (tăng tốc hợp lệ của game)
----------------------------------------------------------------------
-- khai báo trước (định nghĩa ở phần Anti chạy nhanh bên dưới)
local markChili, chiliActive

local function findChiliTool()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({ char, bp }) do
        if cont then
            for _, t in ipairs(cont:GetChildren()) do
                if t:IsA("Tool") and matchChiliText({ t.Name, t.ToolTip }) then return t end
            end
        end
    end
    return nil
end

local function tryUseChili()
    if os.clock() < State.ChiliCD then return end
    local t = findChiliTool()
    if not t then return end
    State.ChiliCD = os.clock() + 8
    local _, hum = getRoot()
    if not hum then return end
    if t.Parent ~= LocalPlayer.Character then
        hum:EquipTool(t)
        task.wait(0.15)
    end
    pcall(function() t:Activate() end)
    if markChili then markChili() end
end

----------------------------------------------------------------------
-- TP an toàn thông minh
----------------------------------------------------------------------
local function pickSafeSpot(origin, threats)
    local cands = { { pos = origin, bonus = 0, here = true } }

    for _, p in ipairs(Cfg.Safe.Points) do
        table.insert(cands, { pos = p, bonus = 25 })
    end
    for _, r in ipairs(ROOMS) do
        local pos = roomPosition(r)
        if pos then table.insert(cands, { pos = groundAt(pos), bonus = r.enclosed and 40 or 10 }) end
    end

    local away = Vector3.zero
    for _, t in ipairs(threats) do
        local d = origin - t.pos
        if d.Magnitude > 0.1 then away += d.Unit end
    end
    if away.Magnitude > 0.1 then
        table.insert(cands, { pos = groundAt(origin + away.Unit * 120), bonus = 0 })
    end

    local best, bestScore
    for _, c in ipairs(cands) do
        local minD = math.huge
        for _, t in ipairs(threats) do
            local d = (c.pos - t.pos).Magnitude
            if t.shooter then
                if hasLOS(t.pos + Vector3.new(0, 2, 0), c.pos + Vector3.new(0, 1.5, 0), { t.model }) then
                    d = d * 0.1
                end
            elseif segDist(t.pos, origin, c.pos) < 25 and not c.here then
                d = d * 0.3
            end
            minD = math.min(minD, d)
        end
        local score = minD - 0.35 * (c.pos - origin).Magnitude + c.bonus
        if not bestScore or score > bestScore then
            best, bestScore = c, score
        end
    end

    if best and not best.here then return best.pos end
    return nil
end

local function fleeStep(list)
    if os.clock() < State.FleeCD then return end
    local root = getRoot()
    if not root then return end
    local spot = pickSafeSpot(root.Position, list)
    if not spot then return end

    if Cfg.Speed.AutoChili then tryUseChili() end
    if not State.Home then State.Home = root.Position end
    State.Mode = "Chạy trốn"
    tpTo(spot, Cfg.Safe.TpSpeed, nil)
    State.FleeCD = os.clock() + 1
end

----------------------------------------------------------------------
-- Nhặt đồ theo nhiệm vụ
----------------------------------------------------------------------
local function activate(target, src)
    local root = getRoot()
    if typeof(src) == "Instance" and src:IsA("ProximityPrompt") then
        local oldHold, oldLOS, oldDist = src.HoldDuration, src.RequiresLineOfSight, src.MaxActivationDistance
        src.HoldDuration = 0
        src.RequiresLineOfSight = false
        src.MaxActivationDistance = math.max(oldDist, 12)
        if fireproximityprompt then
            pcall(fireproximityprompt, src)
        else
            pcall(function() src:InputHoldBegin() task.wait(0.1) src:InputHoldEnd() end)
        end
        task.wait(0.1)
        if src.Parent then
            src.HoldDuration = oldHold
            src.RequiresLineOfSight = oldLOS
            src.MaxActivationDistance = oldDist
        end
    elseif typeof(src) == "Instance" and src:IsA("ClickDetector") then
        if fireclickdetector then pcall(fireclickdetector, src) end
    elseif target:IsA("Tool") and root and firetouchinterest then
        local h = target:FindFirstChild("Handle")
        if h then
            pcall(firetouchinterest, root, h, 0)
            task.wait()
            pcall(firetouchinterest, root, h, 1)
        end
    end
end

local function collectOnce()
    local root = getRoot()
    if not root then return false end
    local now = os.clock()
    local origin = root.Position

    local best, bestEntry, bestAd, bestScore
    for target, src in pairs(Found.Item) do
        local cool = State.Cool[target]
        if target.Parent and not (cool and cool > now) then
            local ad = getAdornee(target)
            if ad then
                local meta = itemMeta(target, src)
                local entry = matchWanted(meta, false)
                if entry and (Cfg.Collect.Extras or not entry.extra) then
                    local risky = false
                    for _, t in pairs(State.Threats) do
                        if not t.shooter and (t.pos - ad.Position).Magnitude < t.radius * 0.6 then
                            risky = true
                            break
                        end
                    end
                    if not risky then
                        local score = (ad.Position - origin).Magnitude + (entry.extra and 200 or 0)
                        if not bestScore or score < bestScore then
                            best, bestEntry, bestAd, bestScore = target, entry, ad, score
                        end
                    end
                end
            end
        end
    end

    if not best then
        State.Mode = "Nhặt đồ: không thấy món cần"
        return false
    end

    State.Mode = "Nhặt: " .. bestEntry.raw
    local src = Found.Item[best]
    local dir = origin - bestAd.Position
    dir = (dir.Magnitude > 0.1) and dir.Unit or Vector3.new(1, 0, 0)
    local dest = bestAd.Position + dir * 4 + Vector3.new(0, 2, 0)

    local abortFn = function()
        return Cfg.Safe.Enabled and next(State.Threats) ~= nil
    end
    if not tpTo(dest, Cfg.Safe.TpSpeed, abortFn) then return true end

    task.wait(0.15)
    local before = bestEntry
    activate(best, src)
    task.wait(1.0)

    local gone = (not best.Parent) or (typeof(src) == "Instance" and src:IsA("ProximityPrompt") and not src.Enabled)
    local progressed = false
    local ok, fresh = pcall(readGroceryList)
    if ok then
        for _, e in ipairs(fresh) do
            if e.key == before.key and (e.have > before.have or (e.done and not before.done)) then
                progressed = true
            end
        end
        State.Wanted = fresh
    end

    if gone or progressed then
        State.Picks[before.key] = (State.Picks[before.key] or 0) + 1
    else
        State.Cool[best] = os.clock() + 25
        State.Attempts[before.key] = (State.Attempts[before.key] or 0) + 1
        if State.Attempts[before.key] >= 4 then
            State.GiveUp[before.key] = true
            notify("Không nhặt được: " .. before.raw .. " (bỏ qua)")
        end
    end
    return true
end

----------------------------------------------------------------------
-- Bộ não: ưu tiên an toàn > nhặt đồ
----------------------------------------------------------------------
local function brainTick()
    if State.Busy then return end
    local root, hum = getRoot()
    if not root or not hum or hum.Health <= 0 then return end

    local list = threatList()

    if #list > 0 then
        State.ClearSince = nil
        if Cfg.Speed.AutoChili then
            for _, t in ipairs(list) do
                if t.aggro and t.dist < t.radius * 0.8 then tryUseChili() break end
            end
        end
        if Cfg.Safe.Enabled then
            fleeStep(list)
            return
        end
    else
        State.ClearSince = State.ClearSince or os.clock()
    end

    if Cfg.Safe.Enabled and State.Home and Cfg.Safe.ReturnBack and not Cfg.Collect.Enabled
        and State.ClearSince and os.clock() - State.ClearSince > 4 then
        local homeSafe = true
        for _, t in pairs(State.Threats) do
            if (t.pos - State.Home).Magnitude < t.radius then homeSafe = false end
        end
        if homeSafe then
            State.Mode = "Quay lại chỗ cũ"
            local home = State.Home
            State.Home = nil
            tpTo(home, Cfg.Safe.TpSpeed, function() return next(State.Threats) ~= nil end)
            return
        end
    end

    if Cfg.Collect.Enabled then
        collectOnce()
    else
        State.Mode = "Rảnh"
    end
end

task.spawn(function()
    while not Unloaded do
        task.wait(0.25)
        pcall(brainTick)
    end
end)

----------------------------------------------------------------------
-- Né đạn
----------------------------------------------------------------------
task.spawn(function()
    while not Unloaded do
        task.wait(0.04)
        pcall(function()
            if not (Cfg.Dodge.Enabled and Cfg.Dodge.Projectile) then
                if next(Proj) then Proj = {} end
                return
            end
            local root = getRoot()
            if not root or State.Busy then return end
            local now = os.clock()
            if now < State.DodgeCD then return end
            local rp = root.Position

            for part, info in pairs(Proj) do
                if not part.Parent then
                    Proj[part] = nil
                elseif now - info.born > 3 and not info.named then
                    Proj[part] = nil
                else
                    local v = part.AssemblyLinearVelocity
                    local sp = v.Magnitude
                    if sp >= 70 then
                        local t = (rp - part.Position):Dot(v) / (sp * sp)
                        if t > 0.02 and t < 0.8 then
                            local hitPoint = part.Position + v * t
                            if (hitPoint - rp).Magnitude < 6 then
                                local side = Vector3.new(-v.Z, 0, v.X)
                                if side.Magnitude > 0.01 then
                                    side = side.Unit
                                    if (rp - hitPoint):Dot(side) < 0 then side = -side end
                                    local yv = root.AssemblyLinearVelocity.Y
                                    root.AssemblyLinearVelocity = Vector3.new(side.X * 55, yv, side.Z * 55)
                                    State.DodgeCD = now + 0.45
                                    State.Grace = now + 0.5
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end)
    end
end)

task.spawn(function()
    while not Unloaded do
        task.wait(0.1)
        pcall(function()
            if not (Cfg.Dodge.Enabled and Cfg.Dodge.Strafe) or State.Busy then return end
            local now = os.clock()
            if now < State.StrafeNext then return end
            local root, hum = getRoot()
            if not root or not hum then return end

            local nearest, nd
            for _, t in pairs(State.Threats) do
                if t.shooter and (not nd or t.dist < nd) then nearest, nd = t, t.dist end
            end
            if not nearest then return end

            local dir = (root.Position - nearest.pos) * Vector3.new(1, 0, 1)
            if dir.Magnitude < 1 then return end
            local side = Vector3.new(-dir.Z, 0, dir.X).Unit * State.StrafeSign
            State.StrafeSign = -State.StrafeSign
            State.StrafeNext = now + 0.55

            task.spawn(function()
                local t0 = os.clock()
                while os.clock() - t0 < 0.3 and not Unloaded do
                    hum:Move(side, false)
                    RunService.Heartbeat:Wait()
                end
            end)
        end)
    end
end)

----------------------------------------------------------------------
-- Độ sáng: Thấp / Vừa / Cao (có trần, không chói)
----------------------------------------------------------------------
local LightOrig = nil
local LightPresets = {
    ["Thấp"] = { Brightness = 1.5, Ambient = 60,  Outdoor = 70,  Exposure = 0.15 },
    ["Vừa"]  = { Brightness = 2.0, Ambient = 95,  Outdoor = 105, Exposure = 0.35 },
    ["Cao"]  = { Brightness = 2.6, Ambient = 130, Outdoor = 140, Exposure = 0.55 },
}

local function restoreLight()
    if not LightOrig then return end
    Lighting.Brightness = LightOrig.Brightness
    Lighting.Ambient = LightOrig.Ambient
    Lighting.OutdoorAmbient = LightOrig.Outdoor
    Lighting.ExposureCompensation = LightOrig.Exposure
    LightOrig = nil
end

local function applyLight()
    local p = Cfg.Light.Enabled and LightPresets[Cfg.Light.Level] or nil
    if not p then
        restoreLight()
        return
    end
    if not LightOrig then
        LightOrig = {
            Brightness = Lighting.Brightness, Ambient = Lighting.Ambient,
            Outdoor = Lighting.OutdoorAmbient, Exposure = Lighting.ExposureCompensation,
        }
    end
    local function lift(orig, v) return Color3.fromRGB(math.max(orig.R * 255, v), math.max(orig.G * 255, v), math.max(orig.B * 255, v)) end
    Lighting.Brightness = math.max(LightOrig.Brightness, p.Brightness)
    Lighting.Ambient = lift(LightOrig.Ambient, p.Ambient)
    Lighting.OutdoorAmbient = lift(LightOrig.Outdoor, p.Outdoor)
    Lighting.ExposureCompensation = math.max(LightOrig.Exposure, p.Exposure)
end

task.spawn(function()
    while not Unloaded do
        task.wait(0.5)
        pcall(applyLight)
    end
end)

----------------------------------------------------------------------
-- Tăng tốc thích nghi (tự lùi khi bị server giật lại)
----------------------------------------------------------------------
local Sp = { lastGame = 16, applied = nil, cap = 2.0, lockUntil = 0, lastPos = nil, lastT = 0, strikes = 0 }

table.insert(Conns, RunService.Heartbeat:Connect(function()
    if Unloaded then return end
    pcall(function()
        local root, hum = getRoot()
        if not root or not hum then return end

        local cur = hum.WalkSpeed
        if Sp.applied == nil or math.abs(cur - Sp.applied) > 0.01 then Sp.lastGame = cur end

        if not Cfg.Speed.Enabled then
            if Sp.applied then
                hum.WalkSpeed = Sp.lastGame
                Sp.applied = nil
            end
            Sp.lastPos = nil
            return
        end

        local now = os.clock()
        local mult = math.min(Cfg.Speed.Mult, Sp.cap)

        if now - Sp.lastT >= 0.1 then
            local pos = root.Position
            if Sp.lastPos and not State.Busy then
                local moved = (pos - Sp.lastPos).Magnitude
                local expected = Sp.lastGame * mult * (now - Sp.lastT)
                if moved > math.max(10, expected * 3) then
                    Sp.strikes += 1
                    Sp.cap = math.max(1, mult - 0.15)
                    Sp.lockUntil = now + 6
                    if Sp.strikes == 1 or Sp.strikes % 5 == 0 then
                        notify(string.format("Server giật lại - hạ hệ số tốc độ còn x%.2f", Sp.cap))
                    end
                end
            end
            if State.Busy then Sp.lastPos = nil else Sp.lastPos = pos end
            Sp.lastT = now
        end

        if now < Sp.lockUntil or Sp.lastGame > 20 then mult = 1 end
        if Cfg.Guard.Enabled and chiliActive and not chiliActive() then mult = 1 end

        if mult <= 1.001 then
            if Sp.applied then
                hum.WalkSpeed = Sp.lastGame
                Sp.applied = nil
            end
            return
        end

        local target = Sp.lastGame * mult
        if math.abs(hum.WalkSpeed - target) > 0.01 then hum.WalkSpeed = target end
        Sp.applied = target
    end)
end))


----------------------------------------------------------------------
-- ANTI CHẠY NHANH (Speed Guard)
--  * Không có ớt / buff của game  -> chạy nhanh hơn tốc độ chuẩn bị giật lại
--  * Có ớt (dùng tay, auto, hoặc game gắn buff) -> cho chạy nhanh đúng thời gian
--  * Chặn cả kiểu tăng WalkSpeed lẫn kiểu dịch CFrame (đo vận tốc thật theo vị trí)
----------------------------------------------------------------------
local Guard = {
    root = nil, base = nil, born = 0, hist = {}, over = 0, strikes = 0,
    lockUntil = 0, chiliUntil = 0, chiliStart = 0,
    buffed = false, buffT = 0, toolT = 0, lastNotify = 0,
    watched = setmetatable({}, { __mode = "k" }),
}
local BUFF_KEYS = { "chili", "chilli", "pepper", "spicy", "haste", "speedboost", "speedbuff", "boost" }

local function hasBuff(char, hum)
    for _, inst in ipairs({ char, hum }) do
        for k, v in pairs(inst:GetAttributes()) do
            local lk = tostring(k):lower()
            for _, key in ipairs(BUFF_KEYS) do
                if lk:find(key, 1, true) and v ~= false and v ~= 0 and v ~= "" then return true end
            end
        end
    end
    for _, c in ipairs(char:GetChildren()) do
        if c:IsA("ValueBase") or c:IsA("Folder") or c:IsA("Configuration") then
            local ln = c.Name:lower()
            for _, key in ipairs(BUFF_KEYS) do
                if ln:find(key, 1, true) then return true end
            end
        end
    end
    return false
end

markChili = function()
    local now = os.clock()
    if now >= Guard.chiliUntil then Guard.chiliStart = now end
    Guard.chiliUntil = now + Cfg.Guard.ChiliTime
end

chiliActive = function()
    return os.clock() < Guard.chiliUntil or Guard.buffed
end

local function watchTools()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    for _, cont in ipairs({ char, bp }) do
        if cont then
            for _, t in ipairs(cont:GetChildren()) do
                if t:IsA("Tool") and not Guard.watched[t] and matchChiliText({ t.Name, t.ToolTip }) then
                    Guard.watched[t] = true
                    t.Activated:Connect(markChili)                 -- bấm dùng ớt
                    t.AncestryChanged:Connect(function(_, parent)  -- ớt bị tiêu thụ (biến mất)
                        if parent == nil then markChili() end
                    end)
                end
            end
        end
    end
end

local function guardStep()
    if not Cfg.Guard.Enabled then
        Guard.root = nil
        return
    end
    local root, hum = getRoot()
    local now = os.clock()
    if not root or not hum or hum.Health <= 0 then
        Guard.root = nil
        return
    end

    if Guard.root ~= root then -- nhân vật mới (hồi sinh)
        Guard.root, Guard.born, Guard.hist, Guard.base, Guard.over = root, now, {}, nil, 0
        Guard.lockUntil = 0
    end

    if now - Guard.toolT > 1 then
        Guard.toolT = now
        watchTools()
    end
    if now - Guard.buffT > 0.2 then
        Guard.buffT = now
        Guard.buffed = hasBuff(LocalPlayer.Character, hum)
    end

    local chili = chiliActive()

    -- tốc độ chuẩn: lấy sau khi hồi sinh ~1.2s khi chưa có buff
    if not Guard.base then
        if now - Guard.born > 1.2 and not chili then
            Guard.base = math.max(hum.WalkSpeed, 8)
        end
        return
    end
    local base = Guard.base

    -- ớt do game gắn: kéo dài thời gian ớt khi WalkSpeed của game đang cao
    if now < Guard.chiliUntil and Sp.lastGame > base * 1.05 then
        Guard.chiliUntil = math.max(Guard.chiliUntil, math.min(now + 1.5, Guard.chiliStart + 60))
    end

    local tol = Cfg.Guard.Tol

    -- 1) WalkSpeed bị nâng mà không có ớt -> trả về chuẩn ngay trong frame đó
    if not chili and hum.WalkSpeed > base * tol + 0.01 then
        hum.WalkSpeed = base
        Sp.applied = nil
    end

    -- ghi lịch sử vị trí
    local pos = root.Position
    table.insert(Guard.hist, { t = now, p = pos })
    while #Guard.hist > 2 and now - Guard.hist[1].t > 1.0 do table.remove(Guard.hist, 1) end

    local skip = State.Busy or now < State.Grace or hum.Sit or root.Anchored or now - Guard.born < 1.5
    if skip then
        Guard.hist = { { t = now, p = pos } }
        Guard.over = 0
        return
    end

    -- đang bị khóa sau khi vi phạm: ép vận tốc ngang <= chuẩn
    if not chili and now < Guard.lockUntil then
        hum.WalkSpeed = math.min(hum.WalkSpeed, base)
        local v = root.AssemblyLinearVelocity
        local h = Vector3.new(v.X, 0, v.Z)
        local cap = base * tol
        if h.Magnitude > cap then
            local c = h.Unit * cap
            root.AssemblyLinearVelocity = Vector3.new(c.X, v.Y, c.Z)
        end
    end

    local n = #Guard.hist
    if n < 4 then return end

    -- server tự dịch chuyển (nhiệm vụ, thang máy...) -> chấp nhận, không giật lại
    local last, prev = Guard.hist[n], Guard.hist[n - 1]
    if ((last.p - prev.p) * Vector3.new(1, 0, 1)).Magnitude > 60 then
        Guard.hist = { last }
        Guard.over = 0
        return
    end

    -- vận tốc ngang thật đo qua ~0.3s
    local ref = Guard.hist[1]
    for i = n, 1, -1 do
        if now - Guard.hist[i].t >= 0.3 then ref = Guard.hist[i] break end
    end
    local dt = now - ref.t
    if dt < 0.15 then return end
    local speed = ((pos - ref.p) * Vector3.new(1, 0, 1)).Magnitude / dt

    local refSpeed = chili and math.max(hum.WalkSpeed, Sp.lastGame, base) or base
    local limit = refSpeed * tol + 2

    if speed > limit then
        Guard.over += 1
    else
        Guard.over = math.max(0, Guard.over - 1)
    end

    if Guard.over >= 5 then
        Guard.over = 0
        Guard.strikes += 1
        Guard.lockUntil = now + 1.2

        if not chili then
            hum.WalkSpeed = base
            Sp.applied = nil
        end

        if Cfg.Guard.Rubber then
            local back = Guard.hist[1].p
            local rot = root.CFrame - root.CFrame.Position
            root.CFrame = CFrame.new(back) * rot
            root.AssemblyLinearVelocity = Vector3.zero
        end
        Guard.hist = {}

        if now - Guard.lastNotify > 3 then
            Guard.lastNotify = now
            notify(string.format("Anti chạy nhanh: %.0f > %.0f studs/s %s - đã giật lại (lần %d)",
                speed, limit, chili and "(đang có ớt)" or "(không có ớt)", Guard.strikes))
        end
    end
end

table.insert(Conns, RunService.Stepped:Connect(function()
    if Unloaded then return end
    pcall(guardStep)
end))

----------------------------------------------------------------------
-- Giao diện Orion
----------------------------------------------------------------------
local ToggleGui
local function unload()
    Unloaded = true
    if ToggleGui then pcall(function() ToggleGui:Destroy() end) end
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    pcall(restoreLight)
    pcall(function()
        local _, hum = getRoot()
        if hum and Sp.applied then hum.WalkSpeed = Sp.lastGame end
    end)
    clearAll()
    Folder:Destroy()
    pcall(function() OrionLib:Destroy() end)
    if getgenv then getgenv().MM_ESP_UNLOAD = nil end
end
if getgenv then getgenv().MM_ESP_UNLOAD = unload end

-- Chams 7 màu cho quái (như PetaPeta)
task.spawn(function()
    while not Unloaded do
        local c = Color3.fromHSV((tick() * 0.35) % 1, 1, 1)
        for _, v in pairs(Visuals) do
            if v.kind == "Mob" and v.hl then
                v.hl.FillColor = c
                v.hl.OutlineColor = c
            end
        end
        task.wait(0.05)
    end
end)

local Window = OrionLib:MakeWindow({
    Name = "MorrowMart PRO",
    HidePremium = false,
    SaveConfig = false,
    IntroEnabled = false,
})

local ICON = "rbxassetid://4483345998"
local TabESP     = Window:MakeTab({ Name = "ESP",       Icon = ICON, PremiumOnly = false })
local TabSurvive = Window:MakeTab({ Name = "Sinh tồn",  Icon = ICON, PremiumOnly = false })
local TabMisc    = Window:MakeTab({ Name = "Tiện ích",  Icon = ICON, PremiumOnly = false })

-- ESP -----------------------------------------------------------------
local function espToggle(name, kind)
    TabESP:AddToggle({ Name = name, Default = false, Callback = function(v)
        Cfg[kind].Enabled = v
        if not v then clearKind(kind) end
    end })
end
espToggle("Quái (chams 7 màu)", "Mob")
espToggle("Lính (tỉa / súng trường)", "Soldier")
espToggle("NPC", "NPC")
espToggle("Vật phẩm (món cần mua + ớt)", "Item")
TabESP:AddToggle({ Name = "Phòng", Default = false, Callback = function(v) Cfg.Room.Enabled = v end })

-- Sinh tồn ------------------------------------------------------------
local StatusLabel = TabSurvive:AddLabel("Trạng thái: Rảnh")
TabSurvive:AddToggle({ Name = "Tự TP tới chỗ an toàn khi có nguy hiểm", Default = false, Callback = function(v)
    Cfg.Safe.Enabled = v
    if not v then State.Home = nil end
end })
TabSurvive:AddToggle({ Name = "Tự TP nhặt món theo nhiệm vụ", Default = false, Callback = function(v)
    Cfg.Collect.Enabled = v
    if v then
        State.Picks, State.Attempts, State.GiveUp, State.Cool = {}, {}, {}, {}
        notify("Bật tự nhặt. Hãy mở danh sách mua hàng trong game.")
    end
end })
TabSurvive:AddToggle({ Name = "Né đạn", Default = false, Callback = function(v) Cfg.Dodge.Enabled = v end })

-- Tiện ích ------------------------------------------------------------
TabMisc:AddToggle({ Name = "Chỉnh độ sáng", Default = false, Callback = function(v) Cfg.Light.Enabled = v end })
TabMisc:AddDropdown({ Name = "Mức sáng", Default = "Vừa", Options = { "Thấp", "Vừa", "Cao" }, Callback = function(v)
    Cfg.Light.Level = v
end })
TabMisc:AddToggle({ Name = "Chạy nhanh thích nghi", Default = false, Callback = function(v) Cfg.Speed.Enabled = v end })
local GuardLabel = TabMisc:AddLabel("Anti chạy nhanh: tắt")
TabMisc:AddToggle({ Name = "Anti chạy nhanh (chỉ cho chạy nhanh khi có ớt)", Default = false, Callback = function(v)
    Cfg.Guard.Enabled = v
end })
TabMisc:AddButton({ Name = "Gỡ script", Callback = unload })

task.spawn(function()
    while not Unloaded do
        task.wait(0.5)
        pcall(function()
            local n = 0
            for _ in pairs(State.Threats) do n += 1 end
            local want = 0
            for _, e in ipairs(State.Wanted) do
                if not e.done then want += 1 end
            end
            if Cfg.Guard.Enabled then
                GuardLabel:Set(string.format("Anti: bật | chuẩn %s | ớt: %s | vi phạm: %d",
                    Guard.base and string.format("%.1f", Guard.base) or "đang đo",
                    chiliActive() and "CÓ" or "không", Guard.strikes))
            else
                GuardLabel:Set("Anti chạy nhanh: tắt")
            end
            StatusLabel:Set(string.format("Trạng thái: %s | Nguy hiểm: %d | Còn thiếu: %d", State.Mode, n, want))
        end)
    end
end)

notify("Đã tải xong. Bật các chức năng trong từng tab.")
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
    pill.Size = UDim2.fromOffset(46, 46)
    pill.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
    pill.BackgroundTransparency = 1
    pill.Visible = false
    pill.Parent = gui
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local scale = Instance.new("UIScale", pill)
    scale.Scale = 1

    -- viền mặc định (khi không có ảnh viền riêng)
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 2
    stroke.Color = Color3.fromRGB(255, 200, 0)
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = pill

    -- tải ảnh: URL (cần writefile + getcustomasset) -> asset ID -> fallback
    local function loadImage(url, assetId, fileName, fallback)
        if url ~= "" and writefile and getcustomasset then
            local ok, asset = pcall(function()
                local data = game:HttpGet(url)
                if makefolder then pcall(makefolder, "MorrowMartPRO") end
                writefile("MorrowMartPRO/" .. fileName, data)
                return getcustomasset("MorrowMartPRO/" .. fileName)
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
