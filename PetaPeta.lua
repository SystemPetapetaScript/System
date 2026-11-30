-- Sửa link này thành link raw GitHub của file OrionLib (file Orion bạn upload)
-- Ảnh anime cho nút tròn (chọn 1 trong 2 cách, để "" nếu không dùng)
-- Cách 1: link ảnh trực tiếp .png/.jpg (vd link raw GitHub) - cần executor hỗ trợ writefile + getcustomasset
local ANIME_IMAGE_URL = ""
-- Cách 2: ID ảnh đã upload lên Roblox, ví dụ "rbxassetid://123456789"
local ANIME_ASSET_ID = ""

-- Viền cho nút tròn (ảnh .png nền trong suốt, giữa rỗng). Để "" nếu muốn dùng viền gradient mặc định
local BORDER_IMAGE_URL = ""
local BORDER_ASSET_ID = ""   -- hoặc ID Roblox: "rbxassetid://123456789"
local BORDER_EXTRA = 10      -- viền to hơn nút bao nhiêu pixel (tăng nếu viền bị che ảnh)

local ORION_URL = "https://raw.githubusercontent.com/SystemPetapetaScript/System/refs/heads/main/OrionLib.lua"

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local function getGuiParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    return CoreGui
end

-- Ghi nhớ các GUI có sẵn trước khi load Orion (để sau này nhận ra GUI của Orion)
local guiBefore = {}
for _, root in ipairs({ getGuiParent(), CoreGui }) do
    pcall(function()
        for _, g in ipairs(root:GetChildren()) do guiBefore[g] = true end
    end)
end

local OrionLib = loadstring(game:HttpGet(ORION_URL))()

-- Thông báo "Interface Hidden" chỉ hiện 1 lần (những lần đóng menu sau sẽ bị bỏ qua)
do
    local originalNotification = OrionLib.MakeNotification
    local hiddenNoticeShown = false
    OrionLib.MakeNotification = function(self, data, ...)
        if type(data) == "table" and data.Name == "Interface Hidden" then
            if hiddenNoticeShown then return end
            hiddenNoticeShown = true
        end
        return originalNotification(self, data, ...)
    end
end

-- ==========================================
-- INTERFACE ORION
-- ==========================================
local ICON = "rbxassetid://4483345998"

local Window = OrionLib:MakeWindow({
    Name = "FuckHub | PetaPeta",
    HidePremium = true,
    SaveConfig = false,
    ConfigFolder = "FuckHub",
    IntroEnabled = true,
    IntroText = "FuckHub",
    IntroIcon = ICON,
    Icon = ICON,
})

local Tabs = {
    Main    = Window:MakeTab({ Name = "Main",           Icon = ICON, PremiumOnly = false }),
    ESP     = Window:MakeTab({ Name = "ESP & Visuals",  Icon = ICON, PremiumOnly = false }),
    Teleport = Window:MakeTab({ Name = "Teleport",      Icon = ICON, PremiumOnly = false }),
    Credits = Window:MakeTab({ Name = "Info & Credits", Icon = ICON, PremiumOnly = false }),
}

-- ==========================================
-- LOGIC
-- ==========================================

-- 1. CHAMS PETA & ENEMY 
local function getRainbowColor()
    local t = tick()
    local r = math.abs(math.sin(t)) * 255
    local g = math.abs(math.sin(t + 2)) * 255
    local b = math.abs(math.sin(t + 4)) * 255
    return Color3.fromRGB(r, g, b)
end

local function addChamsRGB(model)
    if not model or not model:IsA("Model") then return end
    if not model:FindFirstChild("PetaPetaChams") then
        local highlight = Instance.new("Highlight")
        highlight.Name = "PetaPetaChams"
        highlight.Adornee = model
        highlight.FillColor = Color3.fromRGB(255, 255, 255)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.25
        highlight.OutlineTransparency = 0
        highlight.Parent = model
    end
end

local chamsHighlights = {}

task.spawn(function()
    while true do
        chamsHighlights = {}
        for _, item in pairs(workspace:GetDescendants()) do
            if item:IsA("Model") then
                local name = string.lower(item.Name)
                if string.find(name, "peta")
                    or name == "enemymodel"
                    or name == "enemymodels"
                    or name == "enemymodel_stage6"
                    or name == "enemymodel_stage7"
                    or name == "enemymodel_stage8"
                    or name == "enemymodel_stage9"
                    or name == "enemymodel_stage10"
                    or name == "stage"
                    or name == "enemy" then
                    
                    addChamsRGB(item)
                    local highlight = item:FindFirstChild("PetaPetaChams")
                    if highlight then table.insert(chamsHighlights, highlight) end
                end
            end
        end
        task.wait(2)
    end
end)

task.spawn(function()
    while true do
        local color = getRainbowColor()
        for _, highlight in ipairs(chamsHighlights) do
            highlight.FillColor = color
        end
        task.wait(0.1)
    end
end)

-- 2. ESP ITEM (SMART: 1 label per item, auto-stacks so labels never overlap)
local ESP_MAX_DIST = 500
local LABEL_H = 16
local SLOT_STEP = LABEL_H + 2

local CATEGORY_ORDER = { "NPC", "Keys", "Ofuda", "Candle", "Tools", "Dishes", "Puzzle", "Objects", "Shop" }
local CATEGORIES = {
    NPC     = { title = "NPC & Kids (shows which Warifu)", color = Color3.fromRGB(255, 70, 70), enabled = true },
    Keys    = { title = "Keys",                        color = Color3.fromRGB(255, 215, 0),   enabled = true },
    Ofuda   = { title = "Ofuda & Kamon",               color = Color3.fromRGB(255, 120, 255), enabled = true },
    Candle  = { title = "Candles",                     color = Color3.fromRGB(255, 90, 70),   enabled = true },
    Tools   = { title = "Tools (Mop, Hammer, Rope...)", color = Color3.fromRGB(0, 220, 255),   enabled = true },
    Dishes  = { title = "Bowls & Dishes",              color = Color3.fromRGB(170, 200, 255), enabled = true },
    Puzzle  = { title = "Puzzle (Warifu, Blocks...)",  color = Color3.fromRGB(120, 255, 120), enabled = true },
    Objects = { title = "Box / Safe / Doll / Other",   color = Color3.fromRGB(255, 255, 255), enabled = true },
    Shop    = { title = "Shop Items (Spray, Bell...)", color = Color3.fromRGB(255, 170, 60),  enabled = false },
}

-- MeshId -> {label, category}  (IDs are strings on purpose, they are too long for a number)
local MESH_RULES = {}
local function mesh(cat, name, ids)
    for _, id in ipairs(ids) do
        MESH_RULES[id] = { name, cat }
    end
end

mesh("Keys", "Key", { "14621552245" })
mesh("Keys", "Moon Key", { "138024171500777" })
mesh("Keys", "Sakura Key", { "103615957670258" })
mesh("Keys", "Wave Key", { "124147291746805" })

mesh("Ofuda", "Ofuda", { "14621552594" })
mesh("Ofuda", "Kamon 1", { "78445635589743" })
mesh("Ofuda", "Kamon 2", { "90864877973655" })
mesh("Ofuda", "Kamon 3", { "139087656670001" })

mesh("Candle", "Red Candle", { "95425765471937" })
mesh("Candle", "Candle Stand", { "113824635091846" })

mesh("Tools", "Mop", { "128599228571977" })
mesh("Tools", "Hammer", { "103989385005761" })
mesh("Tools", "Shovel", { "122134318512957" })
mesh("Tools", "Step Ladder", { "111469449040577" })
mesh("Tools", "Fire Extinguisher", { "109238870288548", "117663516673435" })
mesh("Tools", "Lighter", { "105719601831733", "89261601694427" })
mesh("Tools", "Rope", { "81684921461563", "126997057506020", "115906093786919" })

mesh("Dishes", "Dish", { "95226199656060" })
mesh("Dishes", "Tyawan", { "99115393865718" })
mesh("Dishes", "Shiruwan", { "77106447264927", "87563522345335" })
mesh("Dishes", "Oke", { "107130619562083" })

mesh("Puzzle", "Warifu", { "98459106031103", "111494325265925" })
mesh("Puzzle", "Warifu 2", { "88111999225391" })
mesh("Puzzle", "Warifu 3", { "79073638165030" })
mesh("Puzzle", "Bridge Wood", { "71321233541038" })
mesh("Puzzle", "Code Paper", { "14725689307" })
mesh("Puzzle", "Ball", { "103188929205664" })

mesh("Objects", "Doll", { "87090876258729", "120503440085548" })
mesh("Objects", "Old Photo", { "115939359620167" })
mesh("Objects", "TV", { "126055581647891", "128722703886289" })
mesh("Objects", "Child", { "78479442306609" })
mesh("Objects", "Toolbox", { "80914886373321", "126554702116178" })

mesh("Shop", "Spray", { "15658247817" })
mesh("Shop", "Bell", { "107250211521969" })
mesh("Shop", "Cracker", { "14780881251", "14780881207" })

-- Name rules (checked before MeshId because they are more specific, e.g. "Key: Well")
local NAME_EXACT = {
    ["boxbottom"]         = { "Box", "Objects" },
    ["meshes/safe_safe"]  = { "Safe", "Objects" },
    ["dollhead"]          = { "Doll", "Objects" },
    ["key"]               = { "Key", "Keys" },
    ["kidsroomkey"]       = { "Key: Kids Room", "Keys" },
    ["redcandle"]         = { "Red Candle", "Candle" },
    ["mop"]               = { "Mop", "Tools" },
    ["hammer"]            = { "Hammer", "Tools" },
    ["shovel"]            = { "Shovel", "Tools" },
    ["stepladder"]        = { "Step Ladder", "Tools" },
    ["fireextinguisher"]  = { "Fire Extinguisher", "Tools" },
    ["lighter"]           = { "Lighter", "Tools" },
    ["flashlight"]        = { "Flashlight", "Tools" },
    ["rope"]              = { "Rope", "Tools" },
    ["rope2"]             = { "Rope", "Tools" },
    ["pill"]              = { "Pill", "Tools" },
    ["dish"]              = { "Dish", "Dishes" },
    ["tyawan"]            = { "Tyawan", "Dishes" },
    ["shiruwan"]          = { "Shiruwan", "Dishes" },
    ["oke"]               = { "Oke", "Dishes" },
    ["oldphoto"]          = { "Old Photo", "Objects" },
    ["stage10ball"]       = { "Ball", "Puzzle" },
    ["stage12blockpieces"] = { "Block Pieces", "Puzzle" },
}

local function startsWith(s, prefix)
    return string.sub(s, 1, #prefix) == prefix
end

local function spaced(s)
    s = string.gsub(s, "_", " ")
    s = string.gsub(s, "(%l)(%u)", "%1 %2")
    return s
end

local function matchName(name)
    local lower = string.lower(name)
    local exact = NAME_EXACT[lower]
    if exact then return exact[1], exact[2] end

    if startsWith(lower, "key_") then return "Key: " .. spaced(string.sub(name, 5)), "Keys" end
    if startsWith(lower, "stage12key") then return "Key: " .. spaced(string.sub(name, 11)), "Keys" end
    if startsWith(lower, "keyblock_") then return "Block: " .. spaced(string.sub(name, 10)), "Puzzle" end
    if startsWith(lower, "block_") then return "Block: " .. spaced(string.sub(name, 7)), "Puzzle" end
    if startsWith(lower, "stage12piece") then return "Block Piece", "Puzzle" end

    local n = string.match(lower, "^keycandle(%d+)$")
    if n then return "Candle " .. n, "Candle" end
    n = string.match(lower, "^token(%d+)$")
    if n then return "Token " .. n, "Puzzle" end
    n = string.match(lower, "^kamon(%d+)$")
    if n then return "Kamon " .. n, "Ofuda" end
    n = string.match(lower, "^bridgewood(%d+)$")
    if n then return "Bridge Wood " .. n, "Puzzle" end
    n = string.match(lower, "^warifu(%d*)$")
    if n then
        if n == "" or n == "1" then return "Warifu", "Puzzle" end
        return "Warifu " .. n, "Puzzle"
    end

    if string.sub(lower, -5) == "ofuda" then return spaced(name), "Ofuda" end
    return nil
end

local function classify(part)
    local name, cat = matchName(part.Name)
    if name then return name, cat end

    if part.Transparency < 0.99 then
        local parent = part.Parent
        if parent and parent ~= workspace then
            name, cat = matchName(parent.Name)
            if name then return name, cat end
        end
        if part:IsA("MeshPart") then
            local id = string.match(part.MeshId, "%d+")
            local rule = id and MESH_RULES[id]
            if rule then return rule[1], rule[2] end
        end
    end
    return nil
end

-- Ignore anything held by a player / viewmodel / placement preview
local function isExcluded(part)
    local cam = workspace.CurrentCamera
    local node = part
    while node and node ~= workspace do
        if node == cam then return true end
        if node.Parent == workspace and node.Name == "Client" then return true end
        if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then return true end
        node = node.Parent
    end
    return node ~= workspace
end

local espEnabled = false
local espToken = 0
local espGui = nil
local espRenderConn = nil
local espAddedConn = nil
local entries = {}
local npcModels = {}   -- [model] = anchor part

local function getGuiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function createGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "PetaESP"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 50
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local ok = pcall(function() gui.Parent = getGuiParent() end)
    if not ok or not gui.Parent then
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    return gui
end

local function removeEntry(part)
    local e = entries[part]
    if not e then return end
    entries[part] = nil
    if e.model then npcModels[e.model] = nil end
    if e.label then e.label:Destroy() end
    if e.dot then e.dot:Destroy() end
    if e.line then e.line:Destroy() end
end

local function clearAllEntries()
    for part in pairs(entries) do
        removeEntry(part)
    end
end

local function createEntry(part, name, cat, model, yOff)
    local color = CATEGORIES[cat].color

    local line = Instance.new("Frame")
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = color
    line.BackgroundTransparency = 0.4
    line.BorderSizePixel = 0
    line.ZIndex = 1
    line.Visible = false
    line.Parent = espGui

    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Size = UDim2.fromOffset(6, 6)
    dot.BackgroundColor3 = color
    dot.BorderSizePixel = 0
    dot.ZIndex = 2
    dot.Visible = false
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = dot
    dot.Parent = espGui

    local label = Instance.new("TextLabel")
    label.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    label.BackgroundTransparency = 0.5
    label.BorderSizePixel = 0
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 14
    label.TextColor3 = color
    label.Text = name
    label.ZIndex = 3
    label.Visible = false
    local labelCorner = Instance.new("UICorner")
    labelCorner.CornerRadius = UDim.new(0, 4)
    labelCorner.Parent = label
    label.Parent = espGui

    entries[part] = {
        part = part, name = name, cat = cat, model = model, yOff = yOff or 0,
        label = label, dot = dot, line = line,
        text = "", w = 60, sx = 0, sy = 0, dist = 0,
    }
end

local function addEntry(part)
    if entries[part] then return end
    if not part:IsA("BasePart") then return end
    local name, cat = classify(part)
    if not name then return end
    local c = CATEGORIES[cat]
    if not c or not c.enabled then return end
    if isExcluded(part) then return end

    -- parts of a tracked NPC (e.g. the "Child" mesh) must not get a second label
    for model in pairs(npcModels) do
        if part:IsDescendantOf(model) then return end
    end

    -- Smart de-dupe: multi-part items (extinguisher, doll, lighter...) get ONE label
    local pos = part.Position
    for other, e in pairs(entries) do
        local d = (other.Position - pos).Magnitude
        if (e.name == name and d < 3) or (e.cat == cat and d < 1) then
            return
        end
    end
    createEntry(part, name, cat)
end

-- NPC / KIDS (models with a Humanoid)
local function npcName(model)
    local lower = string.lower(model.Name)
    local w = model:GetAttribute("WarifuItemName")
    if type(w) == "string" and w ~= "" then
        local pretty = string.gsub(w, "(%a)(%d)", "%1 %2")
        return "Kid: " .. pretty
    end
    if string.find(lower, "kids") then return "Kid" end
    if startsWith(lower, "crywoman") then return "Cry Woman" end
    if lower == "child" then return "Child" end
    return spaced(model.Name)
end

-- Unlike items, NPCs are also allowed inside Workspace.Client (Mirror copies)
local function isNPCExcluded(model)
    local cam = workspace.CurrentCamera
    local node = model
    while node and node ~= workspace do
        if node == cam then return true end
        if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then return true end
        if string.find(string.lower(node.Name), "cutscene") then return true end
        node = node.Parent
    end
    return node ~= workspace
end

local function addModelEntry(model)
    if npcModels[model] then return end
    if not CATEGORIES.NPC.enabled then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    if isNPCExcluded(model) then return end

    local anchor = model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart", true)
    if not anchor then return end

    local name = npcName(model)
    local pos = anchor.Position
    -- Server copy + Mirror copy of the same NPC -> one label
    for other, e in pairs(entries) do
        if e.cat == "NPC" and e.name == name and (other.Position - pos).Magnitude < 8 then
            return
        end
    end

    -- drop labels already given to loose parts of this NPC
    for part in pairs(entries) do
        if part:IsDescendantOf(model) then removeEntry(part) end
    end

    createEntry(anchor, name, "NPC", model, 2.5)
    npcModels[model] = anchor
end

local function cleanupEntries()
    for part, e in pairs(entries) do
        local bad
        if e.model then
            bad = (not e.model.Parent) or (not part.Parent) or isNPCExcluded(e.model)
        else
            bad = (not part.Parent) or isExcluded(part)
        end
        if bad or (not CATEGORIES[e.cat].enabled) then
            removeEntry(part)
        end
    end
end

local function scanWorkspace()
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("BasePart") then
            pcall(addEntry, d)
        elseif d:IsA("Model") then
            pcall(addModelEntry, d)
        end
        n = n + 1
        if n % 2500 == 0 then task.wait() end
    end
end

local function overlaps(x, y, w, placed)
    for _, r in ipairs(placed) do
        if x < r.x + r.w + 2 and r.x < x + w + 2 and y < r.y + LABEL_H + 1 and r.y < y + LABEL_H + 1 then
            return true
        end
    end
    return false
end

local function renderESP()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    local visible = {}

    for _, e in pairs(entries) do
        local shown = false
        local part = e.part
        if part.Parent then
            local pos = part.Position + Vector3.new(0, e.yOff, 0)
            local dist = (pos - camPos).Magnitude
            if dist <= ESP_MAX_DIST then
                local v, onScreen = cam:WorldToViewportPoint(pos)
                if onScreen and v.Z > 0 then
                    e.sx, e.sy, e.dist = v.X, v.Y, dist
                    visible[#visible + 1] = e
                    shown = true
                end
            end
        end
        if not shown then
            e.label.Visible = false
            e.dot.Visible = false
            e.line.Visible = false
        end
    end

    -- nearest items get the best spot, farther ones get pushed up/down
    table.sort(visible, function(a, b) return a.dist < b.dist end)

    local placed = {}
    for _, e in ipairs(visible) do
        local text = string.format("%s [%dm]", e.name, math.floor(e.dist))
        if e.text ~= text then
            e.text = text
            e.w = math.floor(#text * 6.8) + 12
            e.label.Text = text
            e.label.Size = UDim2.fromOffset(e.w, LABEL_H)
        end

        local w = e.w
        local x = e.sx - w / 2
        local baseY = e.sy - LABEL_H - 6
        local belowY = e.sy + 6

        local chosenY, moved = nil, false
        for k = 0, 8 do
            local upY = baseY - k * SLOT_STEP
            if not overlaps(x, upY, w, placed) then
                chosenY, moved = upY, (k > 0)
                break
            end
            if k <= 3 then
                local downY = belowY + k * SLOT_STEP
                if not overlaps(x, downY, w, placed) then
                    chosenY, moved = downY, true
                    break
                end
            end
        end

        e.dot.Position = UDim2.fromOffset(e.sx, e.sy)
        e.dot.Visible = true

        if chosenY then
            placed[#placed + 1] = { x = x, y = chosenY, w = w }
            e.label.Position = UDim2.fromOffset(x, chosenY)
            e.label.TextTransparency = math.clamp((e.dist - 150) / 500, 0, 0.5)
            e.label.Visible = true

            if moved then
                local lx, ly = x + w / 2, chosenY + LABEL_H / 2
                local dx, dy = lx - e.sx, ly - e.sy
                local len = math.sqrt(dx * dx + dy * dy)
                e.line.Size = UDim2.fromOffset(len, 1)
                e.line.Position = UDim2.fromOffset((lx + e.sx) / 2, (ly + e.sy) / 2)
                e.line.Rotation = math.deg(math.atan2(dy, dx))
                e.line.Visible = true
            else
                e.line.Visible = false
            end
        else
            -- no free slot nearby: show only the dot, never stack on top of others
            e.label.Visible = false
            e.line.Visible = false
        end
    end
end

local function setESPMode(on)
    espEnabled = on
    espToken = espToken + 1
    local token = espToken

    if espRenderConn then espRenderConn:Disconnect() espRenderConn = nil end
    if espAddedConn then espAddedConn:Disconnect() espAddedConn = nil end
    clearAllEntries()
    if espGui then espGui:Destroy() espGui = nil end

    if not on then return end

    espGui = createGui()
    espRenderConn = RunService.RenderStepped:Connect(renderESP)
    espAddedConn = workspace.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            task.delay(0.2, function()
                if espEnabled and token == espToken then
                    pcall(addEntry, d)
                end
            end)
        elseif d:IsA("Model") then
            task.delay(0.6, function()
                if espEnabled and token == espToken then
                    pcall(addModelEntry, d)
                end
            end)
        end
    end)

    task.spawn(function()
        while espEnabled and token == espToken do
            cleanupEntries()
            scanWorkspace()
            for _ = 1, 4 do
                task.wait(0.5)
                if not (espEnabled and token == espToken) then return end
                cleanupEntries()
            end
        end
    end)
end

-- 2b. KID BOX X-RAY (nhìn xuyên hộp gỗ thấy đứa trẻ bên trong)
local XRAY_MARGIN = 3          -- sai số khi kiểm tra đứa trẻ nằm trong hộp (studs)
local XRAY_KID_MESH = "78479442306609"

local XRAY_STYLES = {
    kidbox    = { color = Color3.fromRGB(255, 80, 200),  fill = 0.55, text = "KID IN BOX", hl = true,  tag = true,  tracer = true  },
    kidhidden = { color = Color3.fromRGB(255, 80, 200),  fill = 0.2,  text = "",           hl = true,  tag = false, tracer = false },
    kid       = { color = Color3.fromRGB(255, 70, 70),   fill = 0.3,  text = "KID",        hl = true,  tag = true,  tracer = true  },
    emptybox  = { color = Color3.fromRGB(150, 150, 150), fill = 1,    text = "Empty box",  hl = false, tag = true,  tracer = false },
}

local xrayEnabled = false
local xrayShowEmpty = false
local xrayTracers = true
local xrayToken = 0
local xrayGui = nil          -- ScreenGui (tracers)
local xrayFolder = nil       -- Folder (billboards)
local xrayRenderConn = nil
local xrayLastText = 0
local xrayItems = {}         -- [instance] = item

local function xrayAnchor(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function xrayBounds(inst)
    if inst:IsA("Model") then
        local ok, cf, size = pcall(inst.GetBoundingBox, inst)
        if ok then return cf, size end
        return nil
    end
    return inst.CFrame, inst.Size
end

local function isXrayKidModel(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if model:GetAttribute("WarifuItemName") then return true end
    local lower = string.lower(model.Name)
    return string.find(lower, "kid", 1, true) ~= nil or string.find(lower, "child", 1, true) ~= nil
end

local function isBoxName(lower)
    return string.find(lower, "box", 1, true) ~= nil and string.find(lower, "tool", 1, true) == nil
end

-- Quét map: trả về danh sách đứa trẻ + danh sách hộp (và hộp nào có trẻ bên trong)
local function collectXray()
    local kids, kidParts, boxes, seenBox = {}, {}, {}, {}
    local n = 0

    local function addBoxCandidate(inst)
        if seenBox[inst] then return true end
        local anchor = xrayAnchor(inst)
        if not anchor then return false end
        local cf, size = xrayBounds(inst)
        if not cf then return false end
        if size.Magnitude > 40 then return false end   -- model quá to (cả map) -> bỏ
        for _, b in ipairs(boxes) do
            if (b.anchor.Position - anchor.Position).Magnitude < 1.5 then
                seenBox[inst] = true
                return true
            end
        end
        seenBox[inst] = true
        boxes[#boxes + 1] = { inst = inst, anchor = anchor, cf = cf, size = size, hasKid = false }
        return true
    end

    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Model") then
            if isXrayKidModel(d) then
                if not isNPCExcluded(d) then
                    local hum = d:FindFirstChildOfClass("Humanoid")
                    local a = d:FindFirstChild("HumanoidRootPart") or d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)
                    if hum and hum.Health > 0 and a then
                        kids[#kids + 1] = { inst = d, anchor = a, pos = a.Position }
                    end
                end
            elseif isBoxName(string.lower(d.Name)) and not isExcluded(d) then
                addBoxCandidate(d)
            end
        elseif d:IsA("BasePart") then
            local lower = string.lower(d.Name)
            if d:IsA("MeshPart") and d.Transparency < 0.99 then
                local id = string.match(d.MeshId, "%d+")
                if id == XRAY_KID_MESH or lower == "child" then
                    if not isNPCExcluded(d) then kidParts[#kidParts + 1] = d end
                end
            end
            if isBoxName(lower) and not isExcluded(d) then
                local p = d.Parent
                local ok = false
                if p and p:IsA("Model") and p ~= workspace then
                    ok = addBoxCandidate(p)
                end
                if not ok then addBoxCandidate(d) end
            end
        end
        n = n + 1
        if n % 2500 == 0 then task.wait() end
    end

    -- phần "Child" lẻ (không thuộc model đứa trẻ nào) cũng tính là đứa trẻ
    for _, part in ipairs(kidParts) do
        local inside = false
        for _, k in ipairs(kids) do
            if part:IsDescendantOf(k.inst) then inside = true break end
        end
        if not inside then
            kids[#kids + 1] = { inst = part, anchor = part, pos = part.Position }
        end
    end

    -- hộp nào có đứa trẻ bên trong
    local kidInBox = {}
    local half = Vector3.new(XRAY_MARGIN, XRAY_MARGIN, XRAY_MARGIN)
    for _, b in ipairs(boxes) do
        local h = b.size / 2 + half
        for _, k in ipairs(kids) do
            local inside = k.inst:IsDescendantOf(b.inst)
            if not inside then
                local rel = b.cf:PointToObjectSpace(k.pos)
                inside = math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y and math.abs(rel.Z) <= h.Z
            end
            if inside then
                b.hasKid = true
                kidInBox[k.inst] = true
            end
        end
    end

    return kids, boxes, kidInBox
end

local function createXrayGuis()
    local gui = Instance.new("ScreenGui")
    gui.Name = "PetaXrayLines"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 49
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local ok = pcall(function() gui.Parent = getGuiParent() end)
    if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local folder = Instance.new("Folder")
    folder.Name = "PetaXrayTags"
    local ok2 = pcall(function() folder.Parent = getGuiParent() end)
    if not ok2 or not folder.Parent then folder.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    return gui, folder
end

local function destroyXrayItem(item)
    if item.hl then item.hl:Destroy() end
    if item.bb then item.bb:Destroy() end
    if item.line then item.line:Destroy() end
end

local function clearXray()
    for _, item in pairs(xrayItems) do
        destroyXrayItem(item)
    end
    xrayItems = {}
end

local function newXrayItem(inst, anchor)
    local item = { inst = inst, anchor = anchor, text = "", tracer = false }

    local hl = Instance.new("Highlight")
    hl.Name = "PetaXray"
    hl.Adornee = inst
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.OutlineColor = Color3.new(1, 1, 1)
    hl.OutlineTransparency = 0
    hl.Enabled = false
    hl.Parent = inst
    item.hl = hl

    local bb = Instance.new("BillboardGui")
    bb.Name = "PetaXrayTag"
    bb.Adornee = anchor
    bb.AlwaysOnTop = true
    bb.Size = UDim2.fromOffset(170, 24)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.MaxDistance = 3000
    bb.LightInfluence = 0
    bb.Enabled = false
    bb.Parent = xrayFolder
    item.bb = bb

    local tag = Instance.new("TextLabel")
    tag.BackgroundColor3 = Color3.new(0, 0, 0)
    tag.BackgroundTransparency = 0.45
    tag.BorderSizePixel = 0
    tag.Size = UDim2.fromScale(1, 1)
    tag.Font = Enum.Font.GothamBold
    tag.TextSize = 14
    tag.TextStrokeTransparency = 0.5
    tag.Text = ""
    tag.Parent = bb
    Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 6)
    item.tag = tag

    local line = Instance.new("Frame")
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundTransparency = 0.35
    line.BorderSizePixel = 0
    line.ZIndex = 1
    line.Visible = false
    line.Parent = xrayGui
    item.line = line

    return item
end

local function applyXrayStyle(item, mode)
    local st = XRAY_STYLES[mode]
    item.mode = mode
    item.hl.FillColor = st.color
    item.hl.FillTransparency = st.fill
    item.hl.Enabled = st.hl
    item.tag.TextColor3 = st.color
    item.bb.Enabled = st.tag
    item.text = st.text
    item.tracer = st.tracer
    item.line.BackgroundColor3 = st.color
end

local function setXrayItem(seen, inst, anchor, mode)
    seen[inst] = true
    local item = xrayItems[inst]
    if not item or not item.hl.Parent then
        if item then destroyXrayItem(item) end
        item = newXrayItem(inst, anchor)
        xrayItems[inst] = item
    end
    item.anchor = anchor
    if item.mode ~= mode then
        applyXrayStyle(item, mode)
    end
end

local function scanXray(token)
    local kids, boxes, kidInBox = collectXray()
    if not (xrayEnabled and token == xrayToken) then return end

    local seen = {}
    for _, b in ipairs(boxes) do
        if b.hasKid then
            setXrayItem(seen, b.inst, b.anchor, "kidbox")
        elseif xrayShowEmpty then
            setXrayItem(seen, b.inst, b.anchor, "emptybox")
        end
    end
    for _, k in ipairs(kids) do
        setXrayItem(seen, k.inst, k.anchor, kidInBox[k.inst] and "kidhidden" or "kid")
    end

    for inst, item in pairs(xrayItems) do
        if not seen[inst] or not inst.Parent then
            destroyXrayItem(item)
            xrayItems[inst] = nil
        end
    end
end

local function renderXray()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize
    local now = os.clock()
    local updateText = (now - xrayLastText) > 0.15
    if updateText then xrayLastText = now end

    for _, item in pairs(xrayItems) do
        local anchor = item.anchor
        if anchor and anchor.Parent then
            local pos = anchor.Position
            if updateText and item.bb.Enabled then
                item.tag.Text = string.format("%s [%dm]", item.text, math.floor((pos - camPos).Magnitude))
            end

            local showLine = false
            if item.tracer and xrayTracers then
                local v = cam:WorldToViewportPoint(pos)
                if v.Z > 0 then
                    local fx, fy = vp.X / 2, vp.Y
                    local dx, dy = v.X - fx, v.Y - fy
                    local len = math.sqrt(dx * dx + dy * dy)
                    item.line.Size = UDim2.fromOffset(len, 1.5)
                    item.line.Position = UDim2.fromOffset((v.X + fx) / 2, (v.Y + fy) / 2)
                    item.line.Rotation = math.deg(math.atan2(dy, dx))
                    showLine = true
                end
            end
            item.line.Visible = showLine
        else
            item.line.Visible = false
        end
    end
end

local function setXrayMode(on)
    xrayEnabled = on
    xrayToken = xrayToken + 1
    local token = xrayToken

    if xrayRenderConn then xrayRenderConn:Disconnect() xrayRenderConn = nil end
    clearXray()
    if xrayGui then xrayGui:Destroy() xrayGui = nil end
    if xrayFolder then xrayFolder:Destroy() xrayFolder = nil end

    if not on then return end

    xrayGui, xrayFolder = createXrayGuis()
    xrayRenderConn = RunService.RenderStepped:Connect(renderXray)

    task.spawn(function()
        while xrayEnabled and token == xrayToken do
            pcall(scanXray, token)
            task.wait(1.5)
        end
    end)
end

-- In báo cáo quét (console + thông báo) để kiểm tra script có thấy hộp/đứa trẻ không
local function xrayReport()
    local kids, boxes = collectXray()
    local withKid = 0
    print("===== FuckHub X-Ray Report =====")
    for i, k in ipairs(kids) do
        if i > 30 then break end
        print("[KID] " .. k.inst:GetFullName())
    end
    for i, b in ipairs(boxes) do
        if b.hasKid then withKid = withKid + 1 end
        if i <= 40 then
            print(string.format("[BOX] %s | kid inside: %s", b.inst:GetFullName(), tostring(b.hasKid)))
        end
    end
    OrionLib:MakeNotification({
        Name = "X-Ray Report",
        Content = string.format("Kids: %d | Boxes: %d | Boxes with kid: %d (xem console F9)", #kids, #boxes, withKid),
        Image = "rbxassetid://4483345998",
        Time = 8
    })
end

-- 3. SPEED
local speedEnabled = false
local speedLoop = nil
local normalSpeed = 16
local targetSpeed = 32

local function setSpeedMode(on)
    speedEnabled = on
    if speedLoop then
        speedLoop:Disconnect()
        speedLoop = nil
    end
    if on then
        speedLoop = RunService.Heartbeat:Connect(function()
            local char = LocalPlayer.Character
            if char then
                local hum = char:FindFirstChildWhichIsA("Humanoid")
                if hum and hum.WalkSpeed ~= targetSpeed then
                    hum.WalkSpeed = targetSpeed
                end
            end
        end)
    else
        local char = LocalPlayer.Character
        if char then
            local hum = char:FindFirstChildWhichIsA("Humanoid")
            if hum then
                hum.WalkSpeed = normalSpeed
            end
        end
    end
end

-- 4. NOCLIP
local noclipEnabled = false
local noclipLoop = nil
local safeY = nil

local function setNoclipMode(on)
    noclipEnabled = on
    if noclipLoop then
        noclipLoop:Disconnect()
        noclipLoop = nil
    end
    if on then
        noclipLoop = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if char then
                local hum = char:FindFirstChildWhichIsA("Humanoid")
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hum and hrp then
                    for _, v in ipairs(char:GetDescendants()) do
                        if v:IsA("BasePart") then
                            v.CanCollide = false
                        end
                    end
                    if hrp.Position.Y > 2 then
                        if (not safeY) or (hrp.Position.Y > safeY and hrp.Position.Y > 15) then
                            safeY = hrp.Position.Y
                        end
                    end
                    if hrp.Position.Y < -10 then
                        local newY = (safeY and safeY > 10) and safeY or 25
                        hrp.CFrame = CFrame.new(hrp.Position.X, newY, hrp.Position.Z)
                        if hum.Sit then hum.Sit = false end
                        hum.PlatformStand = false
                    end
                end
            end
        end)
    else
        local char = LocalPlayer.Character
        if char then
            for _, v in ipairs(char:GetDescendants()) do
                if v:IsA("BasePart") then
                    v.CanCollide = true
                end
            end
        end
    end
end

-- 5. AURA (AUTO GRAB ZENI&ITEMS)
local auraEnabled = false
local auraLoop = nil
local triggeredPrompts = {}

local function promptFilter(prompt)
    local text = string.lower(prompt.ActionText or "")
    return string.find(text, "search") or string.find(text, "pick up") or string.find(text, "open")
end

local function triggerNearbyPromptsOnce()
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    for _, descendant in pairs(workspace:GetDescendants()) do
        if descendant:IsA("ProximityPrompt") and descendant.Enabled and descendant.Parent and promptFilter(descendant) then
            if descendant.Parent:IsA("BasePart") then
                local distance = (character:WaitForChild("HumanoidRootPart").Position - descendant.Parent.Position).Magnitude
                local uniqueId = descendant:GetDebugId()
                if distance <= descendant.MaxActivationDistance and not triggeredPrompts[uniqueId] then
                    pcall(function()
                        fireproximityprompt(descendant)
                        triggeredPrompts[uniqueId] = true
                    end)
                elseif distance > descendant.MaxActivationDistance and triggeredPrompts[uniqueId] then
                    triggeredPrompts[uniqueId] = nil
                end
            end
        end
    end
end

local function setAuraMode(on)
    auraEnabled = on
    if auraLoop then
        auraLoop:Disconnect()
        auraLoop = nil
    end
    if on then
        auraLoop = RunService.Heartbeat:Connect(function()
            triggerNearbyPromptsOnce()
        end)
    end
end


-- ==========================================
-- 6. TELEPORT (items / tủ trốn / phòng)
-- ==========================================
local HttpService = game:GetService("HttpService")
local TP_UP = Vector3.new(0, 3.5, 0)
local DUMP_DIR = "DUMP"                       -- thư mục do dump_scanner tạo
local CUSTOM_FILE = "FuckHub/custom_rooms.json"

local function notify(text, t)
    pcall(function()
        OrionLib:MakeNotification({ Name = "Teleport", Content = text, Image = "rbxassetid://4483345998", Time = t or 3 })
    end)
end

local function getHRP()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function teleportTo(pos)
    local char = LocalPlayer.Character
    local hrp = getHRP()
    if not (char and hrp) then
        notify("Chưa có nhân vật.")
        return false
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Sit then hum.Sit = false end
    local ok = pcall(function()
        char:PivotTo(CFrame.new(pos))
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)
    return ok
end

-- Tâm + kích thước của Part / Model / Folder
local function boundsOf(inst)
    if inst:IsA("BasePart") then return inst.Position, inst.Size end
    if inst:IsA("Model") then
        local ok, cf, size = pcall(inst.GetBoundingBox, inst)
        if ok and cf then return cf.Position, size end
    end
    local mn, mx, n = nil, nil, 0
    for _, d in ipairs(inst:GetDescendants()) do
        if d:IsA("BasePart") then
            local p = d.Position
            if not mn then
                mn, mx = p, p
            else
                mn = Vector3.new(math.min(mn.X, p.X), math.min(mn.Y, p.Y), math.min(mn.Z, p.Z))
                mx = Vector3.new(math.max(mx.X, p.X), math.max(mx.Y, p.Y), math.max(mx.Z, p.Z))
            end
            n = n + 1
            if n >= 300 then break end
        end
    end
    if mn then return (mn + mx) / 2, mx - mn end
    return nil
end

-- Tìm sàn bên dưới 1 điểm (bắn tia từ tâm phòng xuống)
local function findFloor(center, size)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {}
    if LocalPlayer.Character then ex[#ex + 1] = LocalPlayer.Character end
    if workspace.CurrentCamera then ex[#ex + 1] = workspace.CurrentCamera end
    params.FilterDescendantsInstances = ex
    local reach = (size and size.Y / 2 or 10) + 30
    local res = workspace:Raycast(center + Vector3.new(0, 1, 0), Vector3.new(0, -reach, 0), params)
    if res then return res.Position + Vector3.new(0, 3.5, 0) end
    return nil
end

-- gán nhãn không trùng nhau cho dropdown
local function assignLabels(list, base)
    local count = {}
    for _, e in ipairs(list) do
        local b = base(e)
        count[b] = (count[b] or 0) + 1
        e.label = count[b] > 1 and (b .. " #" .. count[b]) or b
    end
end

local function findByLabel(list, label)
    for _, e in ipairs(list) do
        if e.label == label then return e end
    end
end

local function refreshDropdown(dd, list)
    local opts = {}
    for _, e in ipairs(list) do opts[#opts + 1] = e.label end
    if #opts == 0 then opts = { "(trống - bấm Quét)" } end
    if dd then
        pcall(function() dd:Refresh(opts, true) end)
        pcall(function() dd:Set(opts[1]) end)
    end
end

local function readJson(path)
    if not (isfile and readfile) then return nil end
    local okf, exists = pcall(isfile, path)
    if not (okf and exists) then return nil end
    local ok, raw = pcall(readfile, path)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok2 then return data end
    return nil
end

local function writeJson(path, data)
    if not writefile then return false end
    if makefolder then pcall(makefolder, "FuckHub") end
    local ok, enc = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then return false end
    return (pcall(writefile, path, enc))
end

local function v3FromTable(t)
    if type(t) == "table" and type(t.x) == "number" and type(t.y) == "number" and type(t.z) == "number" then
        return Vector3.new(t.x, t.y, t.z)
    end
end

-- Map có 2 bản: Workspace.Server.MapGenerated (Server) và Workspace.Client.Mirror (Mirror, lệch trục Y).
-- Auto = chọn bản gần chỗ người chơi đang đứng nhất, để không TP nhầm sang bản kia.
local copyFilter = "Auto"
local function copyTag(path)
    if type(path) ~= "string" then return nil end
    if string.find(path, "Client.Mirror", 1, true) then return "Mirror" end
    if string.find(path, "Workspace.Server.", 1, true) then return "Server" end
    return nil
end

local function applyCopyFilter(list, getPos)
    if copyFilter == "All" then return list end
    local want = copyFilter
    if want == "Auto" then
        local hrp = getHRP()
        if not hrp then return list end
        local best, bd = nil, nil
        for _, e in ipairs(list) do
            if e.copy then
                local d = (getPos(e) - hrp.Position).Magnitude
                if not bd or d < bd then bd, best = d, e.copy end
            end
        end
        want = best
        if not want then return list end
    end
    local out = {}
    for _, e in ipairs(list) do
        if not e.copy or e.copy == want then out[#out + 1] = e end
    end
    return out
end

-- ---------- 6a. ITEMS ----------
local tpItemFilter = "All"
local tpIncludeShop = false
local tpItems = {}
local tpItemSel = nil
local tpItemCycle = 0
local ddItems

local function scanItemsTP()
    local list = {}
    local myP = (getHRP() and getHRP().Position) or Vector3.zero
    local n = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        n = n + 1
        if n % 2500 == 0 then task.wait() end
        if d:IsA("BasePart") then
            local ok, name, cat = pcall(classify, d)
            if ok and name and cat and cat ~= "NPC"
                and (cat ~= "Shop" or tpIncludeShop)
                and (tpItemFilter == "All" or tpItemFilter == cat)
                and name ~= "Child"
                and not isExcluded(d) then
                local m = d:FindFirstAncestorOfClass("Model")
                if not (m and m:FindFirstChildOfClass("Humanoid")) then
                    local pos = d.Position
                    local dup = false
                    for _, e in ipairs(list) do
                        local dd = (e.part.Position - pos).Magnitude
                        if (e.name == name and dd < 3) or (e.cat == cat and dd < 1) then dup = true break end
                    end
                    if not dup then
                        list[#list + 1] = { name = name, cat = cat, part = d, dist = (pos - myP).Magnitude }
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    assignLabels(list, function(e) return string.format("%s [%dm]", e.name, math.floor(e.dist)) end)
    tpItems = list
    tpItemCycle = 0
    return list
end

local function refreshItems()
    local list = scanItemsTP()
    refreshDropdown(ddItems, list)
    tpItemSel = list[1] and list[1].label or nil
    notify("Tìm thấy " .. #list .. " item.")
end

local function tpToItem(e)
    if not e then notify("Chưa có item. Bấm 'Quét items'.") return end
    if not (e.part and e.part.Parent) then
        notify("Item đã biến mất (đã nhặt?). Quét lại.")
        return
    end
    teleportTo(e.part.Position + TP_UP)
    notify("TP → " .. e.name)
end

-- ---------- 6b. TỦ TRỐN ----------
local HIDE_WORDS = { "hide", "hiding", "locker", "closet", "wardrobe", "cabinet",
    "cupboard", "tansu", "oshiire", "kakure", "dresser" }
local function isHideName(lower)
    if string.find(lower, "key", 1, true) or string.find(lower, "tool", 1, true) then return false end
    for _, w in ipairs(HIDE_WORDS) do
        if string.find(lower, w, 1, true) then return true end
    end
    return false
end

local tpHides = {}
local tpHideSel = nil
local tpHideAutoFire = true
local ddHides

local function scanHidesTP()
    local list, seen = {}, {}
    local myP = (getHRP() and getHRP().Position) or Vector3.zero
    local n = 0

    local function addTarget(target, prompt)
        if not target or seen[target] or isExcluded(target) then return end
        if string.find(string.lower(target.Name), "broken", 1, true) then return end   -- BrokenHideTansu: không dùng được
        local center, size = boundsOf(target)
        if not center then return end
        -- model quá to (cả map) -> dùng chính phần chứa prompt
        if size.Magnitude > 60 and prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then
            target = prompt.Parent
            if seen[target] then return end
            center = target.Position
        end
        seen[target] = true
        local p = prompt or target:FindFirstChildWhichIsA("ProximityPrompt", true)
        local anchorPos = center
        if p and p.Parent and p.Parent:IsA("BasePart") then anchorPos = p.Parent.Position end
        -- HidingPlayer (ObjectValue) khác nil = đã có người trốn trong tủ
        local occupied = false
        local hpv = target:FindFirstChild("HidingPlayer")
        if hpv and hpv:IsA("ObjectValue") and hpv.Value ~= nil then occupied = true end
        list[#list + 1] = {
            name = target.Name, inst = target, prompt = p, pos = anchorPos,
            dist = (anchorPos - myP).Magnitude, copy = copyTag(target:GetFullName()),
            occupied = occupied,
        }
    end

    for _, d in ipairs(workspace:GetDescendants()) do
        n = n + 1
        if n % 2500 == 0 then task.wait() end
        if d:IsA("ProximityPrompt") then
            local txt = string.lower((d.ActionText or "") .. " " .. (d.ObjectText or ""))
            if string.find(txt, "hide", 1, true) or string.find(txt, "hiding", 1, true)
                or string.find(txt, "locker", 1, true) or string.find(txt, "closet", 1, true) then
                local host = d.Parent
                local target = host
                if host and host:IsA("BasePart") then
                    target = host:FindFirstAncestorOfClass("Model") or host
                end
                addTarget(target, d)
            end
        elseif d:IsA("Model") or d:IsA("BasePart") then
            if isHideName(string.lower(d.Name)) then
                local p = d.Parent
                local skip = d:IsA("BasePart") and p and p:IsA("Model") and isHideName(string.lower(p.Name))
                if not skip then addTarget(d, nil) end
            end
        end
    end

    list = applyCopyFilter(list, function(e) return e.pos end)
    table.sort(list, function(a, b) return a.dist < b.dist end)
    assignLabels(list, function(e)
        return string.format("%s [%dm]%s%s", e.name, math.floor(e.dist),
            e.copy and (" " .. e.copy) or "", e.occupied and " (có người)" or "")
    end)
    tpHides = list
    return list
end

local function refreshHides()
    local list = scanHidesTP()
    refreshDropdown(ddHides, list)
    tpHideSel = list[1] and list[1].label or nil
    notify("Tìm thấy " .. #list .. " tủ trốn.")
end

local function tpToHide(e)
    if not e then notify("Chưa có tủ trốn. Bấm 'Quét tủ trốn'.") return end
    if not (e.inst and e.inst.Parent) then notify("Tủ đã biến mất. Quét lại.") return end
    local pos = e.pos
    if e.prompt and e.prompt.Parent and e.prompt.Parent:IsA("BasePart") then
        pos = e.prompt.Parent.Position
    end
    teleportTo(pos + Vector3.new(0, 2, 0))
    notify("TP → " .. e.name)
    if tpHideAutoFire and e.prompt and e.prompt.Parent and fireproximityprompt then
        task.wait(0.3)
        pcall(fireproximityprompt, e.prompt)
    end
end

-- ---------- 6c. PHÒNG ----------
local ROOM_CONTAINER_SET = {}
for _, nm in ipairs({ "rooms", "room", "areas", "area", "stages", "floors", "zones",
    "locations", "chapters", "levels" }) do ROOM_CONTAINER_SET[nm] = true end

local function isRoomName(lower)
    if string.find(lower, "enemy", 1, true) or string.find(lower, "cutscene", 1, true)
        or string.find(lower, "key", 1, true) then
        return false
    end
    -- RoomA / Room12 ... (không nhận "Rooms", "RoomCells", "RoomCloseWalls", "Roomtemplate")
    if lower ~= "rooms" and string.match(lower, "^room[_ %-]?%a?%d*$") then return true end
    if string.match(lower, "^stage[_ %-]?%d*$") then return true end
    if string.match(lower, "^area[_ %-]?%w*$") or string.match(lower, "^zone[_ %-]?%w*$") then return true end
    if string.match(lower, "^floor[_ %-]?%d+$") then return true end
    if string.match(lower, "%wroom$") or string.match(lower, "[_ ]room$") then return true end
    return false
end

local function roomIdOf(inst)
    local suffix = string.match(inst.Name, "^[Rr]oom[_ %-]?(%w+)$")   -- RoomA -> "A"
    if suffix then return string.upper(suffix) end
    for k, v in pairs(inst:GetAttributes()) do
        local lk = string.lower(tostring(k))
        if (string.find(lk, "id", 1, true) or string.find(lk, "room", 1, true)
            or string.find(lk, "index", 1, true) or string.find(lk, "stage", 1, true))
            and (type(v) == "number" or type(v) == "string") then
            return v
        end
    end
    for _, ch in ipairs(inst:GetChildren()) do
        if ch:IsA("ValueBase") then
            local lk = string.lower(ch.Name)
            if string.find(lk, "id", 1, true) or string.find(lk, "room", 1, true) or string.find(lk, "index", 1, true) then
                local ok, v = pcall(function() return ch.Value end)
                if ok and (type(v) == "number" or type(v) == "string") then return v end
            end
        end
    end
    local num = string.match(inst.Name, "(%d+)")
    if num then return tonumber(num) end
    return nil
end

local tpRooms = {}
local tpRoomSel = nil
local tpRoomIdx = 0
local customSpots = {}
local customName = ""
local ddRooms

local function loadCustomSpots()
    local data = readJson(CUSTOM_FILE)
    customSpots = {}
    if type(data) == "table" then
        for _, s in ipairs(data) do
            if type(s) == "table" and v3FromTable(s) then
                customSpots[#customSpots + 1] = { name = tostring(s.name or "Điểm"), x = s.x, y = s.y, z = s.z }
            end
        end
    end
end

local function saveCustomSpots()
    return writeJson(CUSTOM_FILE, customSpots)
end

local function roomSortKey(e)
    return (type(e.id) == "number") and e.id or math.huge
end

local function scanRoomsTP()
    local list, livePaths = {}, {}
    local n = 0

    -- (1) quét live trong workspace
    for _, d in ipairs(workspace:GetDescendants()) do
        n = n + 1
        if n % 3000 == 0 then task.wait() end
        if d:IsA("Model") or d:IsA("Folder") then
            local lower = string.lower(d.Name)
            local p = d.Parent
            local hit = isRoomName(lower)
                or (p and p ~= workspace and ROOM_CONTAINER_SET[string.lower(p.Name)] == true)
            if hit and not isHideName(lower)
                and not isNPCExcluded(d)
                and not (d:IsA("Model") and d:FindFirstChildOfClass("Humanoid")) then
                -- bounding box cả model hay lệch -> ưu tiên part "Area"/"Prim" làm vùng phòng
                local center, size
                local area = d:FindFirstChild("Area") or d:FindFirstChild("Prim")
                if area and area:IsA("BasePart") then
                    center, size = area.Position, area.Size
                else
                    center, size = boundsOf(d)
                end
                if center and size and size.Magnitude > 0 then
                    local path = d:GetFullName()
                    livePaths[path] = true
                    list[#list + 1] = {
                        name = d.Name, id = roomIdOf(d), pos = center, size = size,
                        path = path, source = "live", inst = d, area = area, copy = copyTag(path),
                    }
                end
            end
        end
    end

    -- (2) phòng từ DUMP/rooms.json (có cả phòng chưa stream)
    local dump = readJson(DUMP_DIR .. "/rooms.json")
    if type(dump) == "table" then
        for _, r in ipairs(dump) do
            if type(r) == "table" and r.inWorkspace ~= false and not livePaths[r.path] then
                local pos = v3FromTable(r.pos)
                if pos then
                    list[#list + 1] = {
                        name = tostring(r.name), id = r.id, pos = pos, size = v3FromTable(r.size),
                        path = r.path, source = "dump", copy = copyTag(r.path),
                    }
                end
            end
        end
    end

    -- (3) điểm đánh dấu từ DUMP/marks.json (vị trí chính xác do bạn đứng)
    local marks = readJson(DUMP_DIR .. "/marks.json")
    if type(marks) == "table" then
        for _, m in ipairs(marks) do
            local pos = type(m) == "table" and v3FromTable(m.pos)
            if pos then
                list[#list + 1] = {
                    name = "Mark " .. tostring(m.index) .. (m.nearestRoom and (" ~" .. tostring(m.nearestRoom)) or ""),
                    id = nil, pos = pos, exact = true, source = "mark",
                }
            end
        end
    end

    -- (4) điểm tự lưu
    for _, s in ipairs(customSpots) do
        list[#list + 1] = { name = s.name, pos = Vector3.new(s.x, s.y, s.z), exact = true, source = "custom" }
    end

    list = applyCopyFilter(list, function(e) return e.pos end)

    table.sort(list, function(a, b)
        local ka, kb = roomSortKey(a), roomSortKey(b)
        if ka ~= kb then return ka < kb end
        if a.name ~= b.name then return a.name < b.name end
        return a.source < b.source
    end)
    assignLabels(list, function(e)
        return string.format("%s%s [%s%s]", e.name, e.id ~= nil and (" (id " .. tostring(e.id) .. ")") or "",
            e.source, e.copy and ("/" .. e.copy) or "")
    end)
    tpRooms = list
    tpRoomIdx = 0
    return list
end

local function refreshRooms()
    local list = scanRoomsTP()
    refreshDropdown(ddRooms, list)
    tpRoomSel = list[1] and list[1].label or nil
    notify("Có " .. #list .. " điểm/phòng.")
end

local function tpToRoom(e)
    if not e then notify("Chưa có phòng. Bấm 'Quét phòng'.") return end
    local pos = e.pos
    if e.area and e.area.Parent then
        pos = e.area.Position
    elseif e.inst and e.inst.Parent then
        local c = boundsOf(e.inst)
        if c then pos = c end
    end
    if e.exact then
        teleportTo(pos + Vector3.new(0, 1, 0))
    else
        -- tới giữa phòng trước (để map stream vào), rồi tìm sàn và hạ xuống
        teleportTo(pos + TP_UP)
        task.wait(0.5)
        local floor = findFloor(pos, e.size)
        if floor then teleportTo(floor) end
    end
    notify("TP → " .. e.label)
end

local function hopRoom(step)
    if #tpRooms == 0 then scanRoomsTP() end
    if #tpRooms == 0 then notify("Không có phòng nào.") return end
    local cur = tpRoomIdx
    if cur == 0 then cur = (step > 0) and 0 or 1 end
    tpRoomIdx = ((cur - 1 + step) % #tpRooms) + 1
    local e = tpRooms[tpRoomIdx]
    tpRoomSel = e.label
    tpToRoom(e)
end

task.spawn(loadCustomSpots)

-- ==========================================
-- ORION UI
-- ==========================================

-- --- TAB MAIN ---
Tabs.Main:AddSection({ Name = "Player" })

Tabs.Main:AddToggle({
    Name = "Auto Grab (Aura Sigma)",
    Default = false,
    Callback = function(state)
        setAuraMode(state)
    end
})

Tabs.Main:AddToggle({
    Name = "Speed Hack (WalkSpeed 32)",
    Default = false,
    Callback = function(state)
        setSpeedMode(state)
    end
})

Tabs.Main:AddToggle({
    Name = "Noclip (Anti-Void Map)",
    Default = false,
    Callback = function(state)
        setNoclipMode(state)
    end
})

-- --- TAB ESP ---
Tabs.ESP:AddSection({ Name = "Visuals & ESP" })

Tabs.ESP:AddToggle({
    Name = "ESP Item (Smart - No Overlap)",
    Default = false,
    Callback = function(state)
        setESPMode(state)
    end
})

Tabs.ESP:AddSection({ Name = "ESP Categories" })

for _, key in ipairs(CATEGORY_ORDER) do
    local cat = CATEGORIES[key]
    Tabs.ESP:AddToggle({
        Name = cat.title,
        Default = cat.enabled,
        Callback = function(state)
            cat.enabled = state
            if espEnabled then
                if state then
                    task.spawn(scanWorkspace)
                else
                    cleanupEntries()
                end
            end
        end
    })
end

Tabs.ESP:AddSection({ Name = "Kid X-Ray (Pro)" })

Tabs.ESP:AddToggle({
    Name = "X-Ray Kids in Wooden Boxes",
    Default = false,
    Callback = function(state)
        setXrayMode(state)
    end
})

Tabs.ESP:AddToggle({
    Name = "Tracers to Kids",
    Default = true,
    Callback = function(state)
        xrayTracers = state
    end
})

Tabs.ESP:AddToggle({
    Name = "Show Empty Boxes",
    Default = false,
    Callback = function(state)
        xrayShowEmpty = state
    end
})

Tabs.ESP:AddButton({
    Name = "Debug: X-Ray Scan Report",
    Callback = function()
        task.spawn(xrayReport)
    end
})

Tabs.ESP:AddParagraph("ESP Chams Rainbow (Auto Active)", "Chams Rainbow PetaPeta and EnemyModel/EnemyModels (Auto Run, no need to turn it on.)")

-- --- TAB TELEPORT ---
Tabs.Teleport:AddSection({ Name = "Nguồn map (Server / Mirror)" })

Tabs.Teleport:AddDropdown({
    Name = "Bản map dùng để TP (Auto = bản gần bạn nhất)",
    Default = "Auto",
    Options = { "Auto", "All", "Mirror", "Server" },
    Callback = function(v)
        copyFilter = v
    end
})

Tabs.Teleport:AddSection({ Name = "Items cần lấy" })

local itemFilterOpts = { "All" }
for _, key in ipairs(CATEGORY_ORDER) do
    if key ~= "NPC" then itemFilterOpts[#itemFilterOpts + 1] = key end
end

Tabs.Teleport:AddDropdown({
    Name = "Lọc loại item",
    Default = "All",
    Options = itemFilterOpts,
    Callback = function(v)
        tpItemFilter = v
    end
})

Tabs.Teleport:AddToggle({
    Name = "Gồm Shop items",
    Default = false,
    Callback = function(state)
        tpIncludeShop = state
    end
})

Tabs.Teleport:AddButton({
    Name = "Quét items (làm mới danh sách)",
    Callback = function() task.spawn(refreshItems) end
})

ddItems = Tabs.Teleport:AddDropdown({
    Name = "Chọn item",
    Default = "(trống - bấm Quét)",
    Options = { "(trống - bấm Quét)" },
    Callback = function(v)
        tpItemSel = v
    end
})

Tabs.Teleport:AddButton({
    Name = "TP tới item đã chọn",
    Callback = function()
        task.spawn(function() tpToItem(findByLabel(tpItems, tpItemSel)) end)
    end
})

Tabs.Teleport:AddButton({
    Name = "TP tới item gần nhất",
    Callback = function()
        task.spawn(function()
            local list = scanItemsTP()
            tpToItem(list[1])
        end)
    end
})

Tabs.Teleport:AddButton({
    Name = "TP item kế tiếp (lần lượt, gần → xa)",
    Callback = function()
        task.spawn(function()
            if #tpItems == 0 then scanItemsTP() end
            if #tpItems == 0 then notify("Không thấy item nào.") return end
            tpItemCycle = (tpItemCycle % #tpItems) + 1
            tpToItem(tpItems[tpItemCycle])
        end)
    end
})

Tabs.Teleport:AddSection({ Name = "Tủ trốn" })

Tabs.Teleport:AddButton({
    Name = "Quét tủ trốn",
    Callback = function() task.spawn(refreshHides) end
})

ddHides = Tabs.Teleport:AddDropdown({
    Name = "Chọn tủ trốn",
    Default = "(trống - bấm Quét)",
    Options = { "(trống - bấm Quét)" },
    Callback = function(v)
        tpHideSel = v
    end
})

Tabs.Teleport:AddToggle({
    Name = "Tự bấm Hide sau khi TP",
    Default = true,
    Callback = function(state)
        tpHideAutoFire = state
    end
})

Tabs.Teleport:AddButton({
    Name = "TP tới tủ đã chọn",
    Callback = function()
        task.spawn(function() tpToHide(findByLabel(tpHides, tpHideSel)) end)
    end
})

Tabs.Teleport:AddButton({
    Name = "TP tới tủ trốn gần nhất",
    Callback = function()
        task.spawn(function()
            local list = scanHidesTP()
            tpToHide(list[1])
        end)
    end
})

Tabs.Teleport:AddSection({ Name = "Phòng" })

Tabs.Teleport:AddButton({
    Name = "Quét phòng (live + DUMP + điểm đã lưu)",
    Callback = function() task.spawn(refreshRooms) end
})

ddRooms = Tabs.Teleport:AddDropdown({
    Name = "Chọn phòng",
    Default = "(trống - bấm Quét)",
    Options = { "(trống - bấm Quét)" },
    Callback = function(v)
        tpRoomSel = v
    end
})

Tabs.Teleport:AddButton({
    Name = "TP tới phòng đã chọn",
    Callback = function()
        task.spawn(function() tpToRoom(findByLabel(tpRooms, tpRoomSel)) end)
    end
})

Tabs.Teleport:AddButton({
    Name = "TP phòng kế tiếp",
    Callback = function() task.spawn(hopRoom, 1) end
})

Tabs.Teleport:AddButton({
    Name = "TP phòng trước đó",
    Callback = function() task.spawn(hopRoom, -1) end
})

Tabs.Teleport:AddSection({ Name = "Lưu điểm tự chọn" })

Tabs.Teleport:AddTextbox({
    Name = "Tên điểm",
    Default = "",
    TextDisappear = false,
    Callback = function(v)
        customName = v
    end
})

Tabs.Teleport:AddButton({
    Name = "Lưu vị trí hiện tại thành điểm",
    Callback = function()
        local hrp = getHRP()
        if not hrp then notify("Chưa có nhân vật.") return end
        local p = hrp.Position
        local name = (customName ~= "" and customName) or ("Điểm " .. (#customSpots + 1))
        customSpots[#customSpots + 1] = { name = name, x = p.X, y = p.Y, z = p.Z }
        local saved = saveCustomSpots()
        notify("Đã lưu '" .. name .. "'" .. (saved and "" or " (chỉ trong RAM, executor không có writefile)"))
        task.spawn(refreshRooms)
    end
})

Tabs.Teleport:AddButton({
    Name = "In danh sách phòng ra console (F9)",
    Callback = function()
        task.spawn(function()
            local list = scanRoomsTP()
            print("===== FuckHub Rooms (" .. #list .. ") =====")
            for i, e in ipairs(list) do
                print(string.format("%d) %s | id=%s | %.0f,%.0f,%.0f | %s", i, e.label, tostring(e.id),
                    e.pos.X, e.pos.Y, e.pos.Z, tostring(e.path or e.source)))
            end
            notify("Đã in " .. #list .. " phòng ra console.")
        end)
    end
})

-- --- TAB CREDITS & INFO ---
Tabs.Credits:AddSection({ Name = "PetaHub Info" })

Tabs.Credits:AddParagraph("Info Script", "ESP Chams Rainbow: PetaPeta, EnemyModel/EnemyModels (Auto)\nESP Item (Smart): NPC/Kids (shows Warifu), Keys, Ofuda, Candle, Tools, Dishes, Puzzle, Box, Safe, Doll... (1 label/item, auto no-overlap)\nAura: Pick Up / Open\nTeleport: Items / Tủ trốn / Phòng (đọc DUMP/rooms.json nếu có)\nSpeed: WalkSpeed 32\nNoclip: Walls Hack | Anti Void\n\nBy: PetaHub")

Tabs.Credits:AddButton({
    Name = "Notification Hub",
    Callback = function()
        OrionLib:MakeNotification({
            Name = "FuckHub",
            Content = "Orion UI loaded successfully!",
            Image = ICON,
            Time = 5
        })
    end
})

OrionLib:Init()

-- ==========================================
-- NÚT BẬT/TẮT MENU (hiện khi menu bị đóng)
-- ==========================================
task.spawn(function()
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")

    -- Tìm GUI của Orion
    local orionGui
    for _ = 1, 100 do
        for _, root in ipairs({ getGuiParent(), CoreGui }) do
            local named = root:FindFirstChild("Orion")
            if named and named:IsA("ScreenGui") then
                orionGui = named
                break
            end
            for _, g in ipairs(root:GetChildren()) do
                if g:IsA("ScreenGui") and not guiBefore[g] and g.Name ~= "FuckHubToggle" then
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

    -- Tìm cửa sổ chính (Frame lớn nhất, đang hiển thị) - chờ intro chạy xong
    local mainWindow
    for _ = 1, 300 do
        local bestArea = 0
        for _, child in ipairs(orionGui:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                local s = child.AbsoluteSize
                if s.X > 250 and s.Y > 150 and s.X * s.Y > bestArea then
                    bestArea = s.X * s.Y
                    mainWindow = child
                end
            end
        end
        if mainWindow then break end
        task.wait(0.1)
    end
    if not mainWindow then return end

    local function openMenu()
        mainWindow.Visible = true
    end

    -- ===== GUI =====
    local gui = Instance.new("ScreenGui")
    gui.Name = "FuckHubToggle"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = false
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = getGuiParent()

    local BASE_POS = UDim2.new(0.5, 0, 0, 14)

    local pill = Instance.new("Frame")
    pill.Name = "Pill"
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.Position = BASE_POS
    pill.Size = UDim2.fromOffset(60, 60)
    pill.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
    pill.BackgroundTransparency = 1
    pill.Visible = false
    pill.Parent = gui

    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local scale = Instance.new("UIScale", pill)
    scale.Scale = 1

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = pill

    -- viền gradient xoay
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.0, Color3.fromRGB(117, 164, 206)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(123, 201, 201)),
        ColorSequenceKeypoint.new(1.0, Color3.fromRGB(224, 138, 175)),
    })
    grad.Parent = stroke

    -- Tải ảnh từ link GitHub (hoặc dùng ID Roblox)
    local function loadImage(url, assetId, fileName, fallback)
        if url ~= "" and writefile and getcustomasset then
            local ok, asset = pcall(function()
                local data = game:HttpGet(url)
                if makefolder then pcall(makefolder, "FuckHub") end
                writefile("FuckHub/" .. fileName, data)
                return getcustomasset("FuckHub/" .. fileName)
            end)
            if ok and asset then return asset end
        end
        if assetId ~= "" then return assetId end
        return fallback
    end

    local avatarImage = loadImage(ANIME_IMAGE_URL, ANIME_ASSET_ID, "avatar.png", "rbxassetid://6031097225")
    local borderImage = loadImage(BORDER_IMAGE_URL, BORDER_ASSET_ID, "border.png", nil)
    local useBorder = borderImage ~= nil

    local icon = Instance.new("ImageLabel")
    icon.Name = "Avatar"
    icon.BackgroundTransparency = 1
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.new(1, -8, 1, -8)
    icon.Image = avatarImage
    icon.ScaleType = Enum.ScaleType.Crop
    icon.ImageTransparency = 1
    icon.Parent = pill
    Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

    -- Viền ảnh (nằm trên ảnh anime)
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

    RunService.RenderStepped:Connect(function()
        if pill.Visible then
            grad.Rotation = (tick() * 90) % 360
        end
    end)

    -- ===== Hiệu ứng hiện / ẩn =====
    local info = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local function tw(obj, props, ti)
        TweenService:Create(obj, ti or info, props):Play()
    end

    local shown = false
    local token = 0

    local function setShown(on)
        shown = on
        token += 1
        local my = token
        if on then
            pill.Position = BASE_POS - UDim2.fromOffset(0, 18)
            pill.Visible = true
            tw(pill, { Position = BASE_POS, BackgroundTransparency = 0.15 })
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

    -- ===== Hover / nhấn =====
    local small = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    hit.MouseEnter:Connect(function()
        tw(scale, { Scale = 1.06 }, small)
        tw(pill, { BackgroundTransparency = 0.05 }, small)
    end)
    hit.MouseLeave:Connect(function()
        tw(scale, { Scale = 1 }, small)
        tw(pill, { BackgroundTransparency = 0.15 }, small)
    end)

    -- ===== Kéo thả + bấm =====
    local dragging, moved, dragStart, startPos = false, false, nil, nil

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = pill.Position
            tw(scale, { Scale = 0.94 }, small)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    tw(scale, { Scale = 1 }, small)
                    if not moved then
                        openMenu()
                    end
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            if delta.Magnitude > 6 then moved = true end
            if moved then
                pill.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end
    end)

    -- ===== Đồng bộ với trạng thái cửa sổ Orion =====
    while gui.Parent do
        if not mainWindow.Parent then
            gui:Destroy()
            break
        end
        local wantShow = (mainWindow.Visible == false)
        if wantShow ~= shown then
            setShown(wantShow)
        end
        task.wait(0.1)
    end
end)
