local ANIME_IMAGE_URL = "https://raw.githubusercontent.com/SystemPetapetaScript/System/refs/heads/main/pic.jpg"
local ANIME_ASSET_ID = ""

local BORDER_IMAGE_URL = ""
local BORDER_ASSET_ID = ""   
local BORDER_EXTRA = 10      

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

-- Snapshot existing GUIs before loading Orion
local guiBefore = {}
for _, root in ipairs({ getGuiParent(), CoreGui }) do
    pcall(function()
        for _, g in ipairs(root:GetChildren()) do guiBefore[g] = true end
    end)
end

local OrionLib = loadstring(game:HttpGet(ORION_URL))()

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
-- LANGUAGE SELECT (English / Vietnamese)
-- ==========================================
local STR = {
    en = {
        tab_main = "Main", tab_esp = "ESP & Visuals", tab_tp = "Teleport", tab_info = "Info & Credits",
        cat_npc = "NPC & Kids (shows which Warifu)", cat_keys = "Keys", cat_ofuda = "Ofuda & Kamon",
        cat_candle = "Candles", cat_tools = "Tools (Mop, Hammer, Rope...)", cat_dishes = "Bowls & Dishes",
        cat_puzzle = "Puzzle (Warifu, Blocks...)", cat_objects = "Box / Safe / Doll / Other",
        cat_shop = "Shop Items (Spray, Bell...)",
        sec_player = "Player", tg_grab = "Auto Grab (Aura Sigma)", tg_speed = "Speed Hack",
        tg_noclip = "Noclip (Anti-Void Map)",
        tg_slim = "Slim Hitbox (fit narrow gaps, no noclip)",
        sec_visuals = "Visuals & ESP", tg_esp = "ESP Item (Smart - No Overlap)", sec_cats = "ESP Categories",
        sec_xray = "Kid X-Ray (Pro)", tg_xray = "X-Ray Kids in Wooden Boxes", tg_tracers = "Tracers to Kids",
        tg_empty = "Show Empty Boxes", btn_xdebug = "Debug: X-Ray Scan Report",
        para_chams_t = "ESP Chams Rainbow (Auto Active)",
        para_chams = "Chams Rainbow PetaPeta and EnemyModel/EnemyModels (Auto Run, no need to turn it on.)",
        xray_title = "X-Ray Report",
        xray_body = "Kids: %d | Boxes: %d | Boxes with kid: %d (see console F9)",
        tp_title = "Teleport", sec_tp = "Smart Teleport",
        btn_tp_item = "TP to Nearest Item (uses ESP categories)",
        btn_tp_hide = "TP to Nearest Hiding Spot (auto Hide)",
        dd_room = "TP to Room (pick to go)", dd_scanning = "(scanning...)", dd_noroom = "(no rooms found)",
        para_tp_t = "Smart TP",
        para_tp = "Item: press repeatedly to hop from near to far (turn on Auto Grab).\nHiding spot: only free spots, broken ones skipped, correct map copy (Server/Mirror) picked automatically.\nRoom: list updates by itself.\nSafe Teleport: skips items/rooms/hiding spots that have Peta nearby.",
        n_noitem = "No items left (enable item types in the ESP tab).",
        n_nohide = "No free hiding spot found.",
        n_tphide = "TP → hiding spot", n_tpto = "TP → %s",
        n_pickroom = "Pick the room again in a moment.",
        sec_info = "PetaHub Info", para_info_t = "Info Script",
        para_info = "ESP Chams Rainbow: PetaPeta, EnemyModel/EnemyModels (Auto)\nESP Item (Smart): NPC/Kids (shows Warifu), Keys, Ofuda, Candle, Tools, Dishes, Puzzle, Box, Safe, Doll... (1 label/item, auto no-overlap)\nAura: Pick Up / Open\nTeleport: Nearest item / Hiding spot / Room (smart)\nSpeed: WalkSpeed 32\nFullbright | Anti-AFK\nAuto Hide: jumps into a hiding spot far from Peta when it gets close\nNoclip: Walls Hack | Anti Void\n\nBy: FuckHub💫",
        btn_notif = "Notification Hub", notif_ok = "Orion UI loaded successfully!",
        dd_fb = "Brightness Level", fb_low = "Low", fb_mid = "Medium", fb_high = "High",
        sec_misc = "Misc", tg_fullbright = "Fullbright (Bright + No Fog)", tg_afk = "Anti-AFK",
        sec_survival = "Survival", tg_autohide = "Auto Hide (when Peta is near)",
        tg_safetp = "Safe Teleport (avoid Peta)",
        n_autohide = "Peta is close! Hiding far away...",
        n_noitem_safe = "No safe item (Peta is next to all of them).",
        n_room_danger = "Peta is near that room - teleport cancelled.",
    },
    vi = {
        tab_main = "Chính", tab_esp = "ESP & Hiển thị", tab_tp = "Dịch chuyển", tab_info = "Thông tin",
        cat_npc = "NPC & Trẻ em (hiện Warifu nào)", cat_keys = "Chìa khóa", cat_ofuda = "Ofuda & Kamon",
        cat_candle = "Nến", cat_tools = "Dụng cụ (Cây lau, Búa, Dây thừng...)", cat_dishes = "Bát & Đĩa",
        cat_puzzle = "Giải đố (Warifu, Khối...)", cat_objects = "Hộp / Két sắt / Búp bê / Khác",
        cat_shop = "Vật phẩm cửa hàng (Xịt, Chuông...)",
        sec_player = "Người chơi", tg_grab = "Tự động nhặt (Aura Sigma)", tg_speed = "Tăng tốc",
        tg_noclip = "Xuyên tường (Chống rơi void)",
        tg_slim = "Thu nhỏ hitbox (chui khe hẹp, không xuyên tường)",
        sec_visuals = "Hiển thị & ESP", tg_esp = "ESP vật phẩm (Thông minh - Không chồng chữ)", sec_cats = "Loại ESP",
        sec_xray = "X-Ray trẻ em (Pro)", tg_xray = "X-Ray trẻ trong hộp gỗ", tg_tracers = "Đường kẻ tới trẻ em",
        tg_empty = "Hiện hộp trống", btn_xdebug = "Debug: Báo cáo quét X-Ray",
        para_chams_t = "ESP Chams cầu vồng (Tự động bật)",
        para_chams = "Chams cầu vồng cho PetaPeta và EnemyModel/EnemyModels (tự chạy, không cần bật.)",
        xray_title = "Báo cáo X-Ray",
        xray_body = "Trẻ: %d | Hộp: %d | Hộp có trẻ: %d (xem console F9)",
        tp_title = "Dịch chuyển", sec_tp = "Dịch chuyển thông minh",
        btn_tp_item = "TP tới Item gần nhất (theo loại bật ở ESP)",
        btn_tp_hide = "TP tới Tủ trốn gần nhất (tự Hide)",
        dd_room = "TP tới Phòng (chọn là đi luôn)", dd_scanning = "(đang quét...)", dd_noroom = "(chưa thấy phòng)",
        para_tp_t = "TP thông minh",
        para_tp = "Item: bấm liên tục để đi hết từ gần tới xa (nên bật Tự động nhặt).\nTủ trốn: chỉ chọn tủ còn trống, bỏ tủ hỏng, tự chọn đúng bản map (Server/Mirror).\nPhòng: danh sách tự cập nhật.\nTP an toàn: bỏ qua item/phòng/tủ có Peta ở gần.",
        n_noitem = "Không còn item nào (hãy bật loại item ở tab ESP).",
        n_nohide = "Không thấy tủ trốn trống.",
        n_tphide = "TP → tủ trốn", n_tpto = "TP → %s",
        n_pickroom = "Chờ một lát rồi chọn lại phòng.",
        sec_info = "Thông tin PetaHub", para_info_t = "Thông tin script",
        para_info = "ESP Chams cầu vồng: PetaPeta, EnemyModel/EnemyModels (Tự động)\nESP vật phẩm (Thông minh): NPC/Trẻ em (hiện Warifu), Chìa khóa, Ofuda, Nến, Dụng cụ, Bát đĩa, Giải đố, Hộp, Két sắt, Búp bê... (1 nhãn/vật, tự tránh chồng chữ)\nAura: Nhặt / Mở\nDịch chuyển: Item gần nhất / Tủ trốn / Phòng (thông minh)\nTốc độ: WalkSpeed 32\nSáng toàn map | Chống AFK\nTự trốn: dịch chuyển vào tủ xa Peta khi Peta lại gần\nXuyên tường: Hack tường | Chống rơi void\n\nBy: FuckHub",
        btn_notif = "Thông báo Hub", notif_ok = "Đã tải giao diện Orion thành công!",
        dd_fb = "Mức sáng", fb_low = "Thấp", fb_mid = "Vừa", fb_high = "Cao",
        sec_misc = "Khác", tg_fullbright = "Sáng toàn map (Bỏ sương mù)", tg_afk = "Chống AFK",
        sec_survival = "Sinh tồn", tg_autohide = "Tự trốn (khi Peta lại gần)",
        tg_safetp = "TP an toàn (tránh Peta)",
        n_autohide = "Peta tới gần! Đang trốn chỗ xa...",
        n_noitem_safe = "Không có item an toàn (Peta đứng cạnh hết).",
        n_room_danger = "Peta đang ở gần phòng đó - đã hủy dịch chuyển.",
    },
}

local LANG = "en"
local function L(key, ...)
    local s = (STR[LANG] and STR[LANG][key]) or STR.en[key] or key
    if select("#", ...) > 0 then
        local ok, r = pcall(string.format, s, ...)
        return ok and r or s
    end
    return s
end

do
    local chosen, langGui
    local ok = pcall(function()
        local TweenService = game:GetService("TweenService")
        local C_MAIN, C_SECOND = Color3.fromRGB(25, 25, 25), Color3.fromRGB(32, 32, 32)
        local C_STROKE, C_TEXT, C_DARK = Color3.fromRGB(60, 60, 60), Color3.fromRGB(240, 240, 240), Color3.fromRGB(150, 150, 150)

        langGui = Instance.new("ScreenGui")
        langGui.Name = "FuckHubLang"
        langGui.ResetOnSpawn = false
        langGui.IgnoreGuiInset = true
        langGui.DisplayOrder = 1000
        langGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        langGui.Parent = getGuiParent()

        local main = Instance.new("Frame")
        main.AnchorPoint = Vector2.new(0.5, 0.5)
        main.Position = UDim2.fromScale(0.5, 0.5)
        main.Size = UDim2.fromOffset(320, 214)
        main.BackgroundColor3 = C_MAIN
        main.BorderSizePixel = 0
        main.Parent = langGui
        Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
        local ms = Instance.new("UIStroke", main)
        ms.Color, ms.Thickness = C_STROKE, 1

        local scale = Instance.new("UIScale", main)
        scale.Scale = 0.9
        TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()

        local function label(text, y, h, size, font, color)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.fromOffset(0, y)
            l.Size = UDim2.new(1, 0, 0, h)
            l.Font, l.TextSize, l.TextColor3, l.Text = font, size, color, text
            l.Parent = main
        end
        label("FuckHub", 16, 28, 22, Enum.Font.GothamBold, C_TEXT)
        label("Select language  ·  Chọn ngôn ngữ", 46, 18, 13, Enum.Font.Gotham, C_DARK)

        local function langButton(text, y, code)
            local b = Instance.new("TextButton")
            b.AnchorPoint = Vector2.new(0.5, 0)
            b.Position = UDim2.new(0.5, 0, 0, y)
            b.Size = UDim2.fromOffset(280, 44)
            b.BackgroundColor3 = C_SECOND
            b.BorderSizePixel = 0
            b.AutoButtonColor = false
            b.Font, b.TextSize, b.TextColor3, b.Text = Enum.Font.GothamSemibold, 15, C_TEXT, text
            b.Parent = main
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
            local st = Instance.new("UIStroke", b)
            st.Color, st.Thickness = C_STROKE, 1
            local ti = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            b.MouseEnter:Connect(function()
                TweenService:Create(b, ti, { BackgroundColor3 = Color3.fromRGB(40, 40, 40) }):Play()
                TweenService:Create(st, ti, { Color = Color3.fromRGB(120, 120, 120) }):Play()
            end)
            b.MouseLeave:Connect(function()
                TweenService:Create(b, ti, { BackgroundColor3 = C_SECOND }):Play()
                TweenService:Create(st, ti, { Color = C_STROKE }):Play()
            end)
            b.MouseButton1Click:Connect(function() chosen = code end)
        end
        langButton("English", 82, "en")
        langButton("Tiếng Việt", 138, "vi")
    end)

    if ok then
        while not chosen and langGui and langGui.Parent do task.wait(0.05) end
    end
    if chosen then LANG = chosen end
    if langGui then pcall(function() langGui:Destroy() end) end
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
    Main    = Window:MakeTab({ Name = L("tab_main"),           Icon = ICON, PremiumOnly = false }),
    ESP     = Window:MakeTab({ Name = L("tab_esp"),  Icon = ICON, PremiumOnly = false }),
    Teleport = Window:MakeTab({ Name = L("tab_tp"),      Icon = ICON, PremiumOnly = false }),
    Credits = Window:MakeTab({ Name = L("tab_info"), Icon = ICON, PremiumOnly = false }),
}

-- ==========================================
-- LOGIC
-- ==========================================

-- 1. CHAMS: PETAPETA & ENEMY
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

-- Builds a descendant list in slices (yielding between slices) so a big map never causes one long
-- frame hitch. fast = true skips the yielding (used when a result is needed immediately).
local function snapshotDescendants(root, fast)
    local out, stack, n = {}, { root }, 0
    while #stack > 0 do
        local inst = table.remove(stack)
        for _, c in ipairs(inst:GetChildren()) do
            out[#out + 1] = c
            stack[#stack + 1] = c
        end
        n = n + 1
        if not fast and n % 400 == 0 then task.wait() end
    end
    return out
end

local chamsHighlights = {}
local chamsSet = setmetatable({}, { __mode = "k" })
local CHAMS_NAMES = {
    enemymodel = true, enemymodels = true, enemymodel_stage6 = true, enemymodel_stage7 = true,
    enemymodel_stage8 = true, enemymodel_stage9 = true, enemymodel_stage10 = true,
    stage = true, enemy = true,
}

local function isChamsTarget(model)
    local name = string.lower(model.Name)
    return string.find(name, "peta") ~= nil or CHAMS_NAMES[name] == true
end

local function trackChams(model)
    local old = chamsSet[model]
    if old and old.Parent then return end
    addChamsRGB(model)
    local hl = model:FindFirstChild("PetaPetaChams")
    if hl then
        chamsSet[model] = hl
        chamsHighlights[#chamsHighlights + 1] = hl
    end
end

-- New models are picked up instantly through the event; the slow rescan below only catches
-- models that were renamed after spawning. (The old loop walked the whole map every 2 seconds.)
workspace.DescendantAdded:Connect(function(d)
    if d:IsA("Model") then
        task.defer(function()
            if d.Parent and isChamsTarget(d) then pcall(trackChams, d) end
        end)
    end
end)

task.spawn(function()
    while true do
        for _, item in ipairs(snapshotDescendants(workspace)) do
            if item.Parent and item:IsA("Model") and isChamsTarget(item) then
                pcall(trackChams, item)
            end
        end
        task.wait(20)
    end
end)

task.spawn(function()
    while true do
        local color = getRainbowColor()
        for i = #chamsHighlights, 1, -1 do
            local hl = chamsHighlights[i]
            if hl.Parent then
                hl.FillColor = color
            else
                table.remove(chamsHighlights, i)
            end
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
    NPC     = { title = L("cat_npc"), color = Color3.fromRGB(255, 70, 70), enabled = true },
    Keys    = { title = L("cat_keys"),                        color = Color3.fromRGB(255, 215, 0),   enabled = true },
    Ofuda   = { title = L("cat_ofuda"),               color = Color3.fromRGB(255, 120, 255), enabled = true },
    Candle  = { title = L("cat_candle"),                     color = Color3.fromRGB(255, 90, 70),   enabled = true },
    Tools   = { title = L("cat_tools"), color = Color3.fromRGB(0, 220, 255),   enabled = true },
    Dishes  = { title = L("cat_dishes"),              color = Color3.fromRGB(170, 200, 255), enabled = true },
    Puzzle  = { title = L("cat_puzzle"),  color = Color3.fromRGB(120, 255, 120), enabled = true },
    Objects = { title = L("cat_objects"),   color = Color3.fromRGB(255, 255, 255), enabled = true },
    Shop    = { title = L("cat_shop"), color = Color3.fromRGB(255, 170, 60),  enabled = false },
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
    for _, d in ipairs(snapshotDescendants(workspace)) do
        if d.Parent then
            if d:IsA("BasePart") then
                pcall(addEntry, d)
            elseif d:IsA("Model") then
                pcall(addModelEntry, d)
            end
        end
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
            for _ = 1, 20 do
                task.wait(0.5)
                if not (espEnabled and token == espToken) then return end
                cleanupEntries()
            end
        end
    end)
end

-- 2b. KID BOX X-RAY
local XRAY_MARGIN = 3          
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

-- Scan the map: returns the list of kids + the list of boxes (and which boxes contain a kid)
local function collectXray()
    local kids, kidParts, boxes, seenBox = {}, {}, {}, {}
    local n = 0

    local function addBoxCandidate(inst)
        if seenBox[inst] then return true end
        local anchor = xrayAnchor(inst)
        if not anchor then return false end
        local cf, size = xrayBounds(inst)
        if not cf then return false end
        if size.Magnitude > 40 then return false end   -- model too large (whole map) -> skip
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

    for _, d in ipairs(snapshotDescendants(workspace)) do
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

    -- loose "Child" parts (not belonging to any kid model) also count as kids
    for _, part in ipairs(kidParts) do
        local inside = false
        for _, k in ipairs(kids) do
            if part:IsDescendantOf(k.inst) then inside = true break end
        end
        if not inside then
            kids[#kids + 1] = { inst = part, anchor = part, pos = part.Position }
        end
    end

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
            task.wait(3)
        end
    end)
end

-- Print the scan report (console + notification) to verify the script detects boxes/kids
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
        Name = L("xray_title"),
        Content = L("xray_body", #kids, #boxes, withKid),
        Image = "rbxassetid://4483345998",
        Time = 8
    })
end

-- 3. SPEED
local speedEnabled = false
local speedLoop = nil
local normalSpeed = 16
local targetSpeed = 32

local function getHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildWhichIsA("Humanoid")
end

local function setSpeedMode(on)
    speedEnabled = on
    if speedLoop then
        speedLoop:Disconnect()
        speedLoop = nil
    end
    local hum = getHumanoid()
    if on then
        if hum and hum.WalkSpeed ~= targetSpeed then normalSpeed = hum.WalkSpeed end
        speedLoop = RunService.Heartbeat:Connect(function()
            local h = getHumanoid()
            if h and h.WalkSpeed ~= targetSpeed then
                h.WalkSpeed = targetSpeed
            end
        end)
    elseif hum then
        hum.WalkSpeed = normalSpeed
    end
end

-- 4. NOCLIP
local noclipEnabled = false
local noclipLoop = nil
local safeY = nil
local NC = { orig = setmetatable({}, { __mode = "k" }), parts = {}, char = nil, refreshAt = 0 }

local function ncRefreshParts(char)
    local parts = {}
    for _, v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then parts[#parts + 1] = v end
    end
    NC.parts, NC.char, NC.refreshAt = parts, char, os.clock() + 0.5
end

-- Put back ONLY the parts we changed, exactly as they were. Setting CanCollide = true on every part
-- (the old behaviour) also switches collision on for accessories and tools, which fattens the hitbox
-- and stops the character from fitting through narrow gaps.
local function ncRestore()
    for part, was in pairs(NC.orig) do
        if part.Parent then part.CanCollide = was end
    end
    NC.orig = setmetatable({}, { __mode = "k" })
    NC.parts, NC.char = {}, nil
end

local function setNoclipMode(on)
    noclipEnabled = on
    if noclipLoop then
        noclipLoop:Disconnect()
        noclipLoop = nil
    end
    if on then
        noclipLoop = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            local hum = char:FindFirstChildWhichIsA("Humanoid")
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not (hum and hrp) then return end

            if NC.char ~= char or os.clock() >= NC.refreshAt then ncRefreshParts(char) end
            local parts = NC.parts
            for i = 1, #parts do
                local v = parts[i]
                -- only write when needed: rewriting every step makes the physics stutter
                if v.CanCollide then
                    if NC.orig[v] == nil then NC.orig[v] = true end
                    v.CanCollide = false
                end
            end

            local y = hrp.Position.Y
            if y > 2 then
                if (not safeY) or (y > safeY and y > 15) then
                    safeY = y
                end
            end
            if y < -10 then
                local newY = (safeY and safeY > 10) and safeY or 25
                hrp.CFrame = CFrame.new(hrp.Position.X, newY, hrp.Position.Z)
                if hum.Sit then hum.Sit = false end
                hum.PlatformStand = false
            end
        end)
    else
        ncRestore()
    end
end

-- 4b. SLIM HITBOX
-- Keeps collisions ON (you still cannot walk through walls) but makes the body thinner, so it fits
-- narrow gaps: head / torso collision is switched off and the root part is narrowed to SL.width.
local SL = { conn = nil, orig = setmetatable({}, { __mode = "k" }), hrp = nil, hrpSize = nil, width = 1 }
local SLIM_PARTS = { "Head", "UpperTorso", "LowerTorso", "Torso" }

local function slimRestore()
    for part, was in pairs(SL.orig) do
        if part.Parent then part.CanCollide = was end
    end
    SL.orig = setmetatable({}, { __mode = "k" })
    if SL.hrp and SL.hrp.Parent and SL.hrpSize then SL.hrp.Size = SL.hrpSize end
    SL.hrp, SL.hrpSize = nil, nil
end

local function setSlimMode(on)
    if SL.conn then
        SL.conn:Disconnect()
        SL.conn = nil
    end
    slimRestore()
    if not on then return end
    SL.conn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        if SL.hrp ~= hrp then
            slimRestore()
            SL.hrp, SL.hrpSize = hrp, hrp.Size
        end
        local size = hrp.Size
        if size.X ~= SL.width or size.Z ~= SL.width then
            hrp.Size = Vector3.new(SL.width, SL.hrpSize.Y, SL.width)
        end
        for _, name in ipairs(SLIM_PARTS) do
            local part = char:FindFirstChild(name)
            if part and part:IsA("BasePart") and part.CanCollide then
                if SL.orig[part] == nil then SL.orig[part] = true end
                part.CanCollide = false
            end
        end
    end)
end

-- 5. AURA (AUTO GRAB ZENI & ITEMS)
local auraEnabled = false
local auraLoop = nil
local triggeredPrompts = {}

local function promptFilter(prompt)
    local text = string.lower(prompt.ActionText or "")
    return string.find(text, "search") or string.find(text, "pick up") or string.find(text, "open")
end

-- Prompts are tracked through events instead of scanning the whole workspace every frame.
local AU = { prompts = {}, conns = {} }

local function triggerNearbyPromptsOnce()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local myPos, now = hrp.Position, os.clock()
    for prompt in pairs(AU.prompts) do
        local host = prompt.Parent
        if host and host:IsA("BasePart") and prompt.Enabled and promptFilter(prompt) then
            local rec = triggeredPrompts[prompt]
            if (myPos - host.Position).Magnitude <= prompt.MaxActivationDistance then
                -- Fire once per visit. If the SAME prompt is still enabled and matching a second later,
                -- the first fire did not go through -> retry (max 3 retries).
                if not rec or (rec.n < 4 and now - rec.t > 1) then
                    local ok = pcall(fireproximityprompt, prompt)
                    if ok then
                        triggeredPrompts[prompt] = { t = now, n = rec and (rec.n + 1) or 1 }
                    end
                end
            elseif rec then
                triggeredPrompts[prompt] = nil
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
    for _, c in ipairs(AU.conns) do c:Disconnect() end
    AU.conns = {}
    triggeredPrompts = {}
    local set = {}
    AU.prompts = set
    if not on then return end

    AU.conns[1] = workspace.DescendantAdded:Connect(function(d)
        if d:IsA("ProximityPrompt") then set[d] = true end
    end)
    AU.conns[2] = workspace.DescendantRemoving:Connect(function(d)
        if set[d] then set[d] = nil end
        triggeredPrompts[d] = nil
    end)
    task.spawn(function()
        for _, d in ipairs(snapshotDescendants(workspace)) do
            if AU.prompts ~= set then return end
            if d.Parent and d:IsA("ProximityPrompt") then set[d] = true end
        end
    end)

    local acc = 0
    auraLoop = RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.12 then return end   -- ~8 checks per second is plenty
        acc = 0
        triggerNearbyPromptsOnce()
    end)
end


-- ==========================================
-- 6. SMART TELEPORT
-- ==========================================
local TP_UP = Vector3.new(0, 3.5, 0)

-- FH = shared state/helpers for the survival features (kept in one table to save local slots)
local FH = { safeTP = true, safeRadius = 45, autoHide = false, dangerDist = 45 }

-- Danger = Peta / EnemyModel*. Positions come from the same models the Chams loop already tracks.
function FH.isEnemy(m)
    local n = string.lower(m.Name)
    if n == "stage" then return false end
    if not (string.find(n, "peta", 1, true) or string.find(n, "enemy", 1, true)) then return false end
    return Players:GetPlayerFromCharacter(m) == nil
end

function FH.enemyPositions()
    local out = {}
    for _, h in ipairs(chamsHighlights) do
        local m = h.Parent
        if m and m.Parent and FH.isEnemy(m) then
            local ok, cf = pcall(m.GetPivot, m)
            if ok and cf then out[#out + 1] = cf.Position end
        end
    end
    return out
end

function FH.minEnemyDist(pos, list)
    local best = math.huge
    for i = 1, #list do
        local d = (list[i] - pos).Magnitude
        if d < best then best = d end
    end
    return best
end

local function notify(text)
    pcall(function()
        OrionLib:MakeNotification({ Name = L("tp_title"), Content = text, Image = "rbxassetid://4483345998", Time = 3 })
    end)
end

local function getHRP()
    local char = LocalPlayer.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function teleportTo(pos)
    local char, hrp = LocalPlayer.Character, getHRP()
    if not (char and hrp) then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Sit then hum.Sit = false end
    return (pcall(function()
        char:PivotTo(CFrame.new(pos))
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end))
end


local function copyTag(inst)
    local path = inst:GetFullName()
    if string.find(path, "Client.Mirror", 1, true) then return "Mirror" end
    if string.find(path, "Workspace.Server.", 1, true) then return "Server" end
    return nil
end

local function autoCopyFilter(list)
    local hrp = getHRP()
    if not hrp then return list end
    local best, bd
    for _, e in ipairs(list) do
        if e.copy then
            local d = (e.pos - hrp.Position).Magnitude
            if not bd or d < bd then bd, best = d, e.copy end
        end
    end
    if not best then return list end
    local out = {}
    for _, e in ipairs(list) do
        if not e.copy or e.copy == best then out[#out + 1] = e end
    end
    return out
end

-- ---------- ITEMS (ESP Categories) ----------
local function scanItems()
    local hrp = getHRP()
    local myP = hrp and hrp.Position or Vector3.zero
    local list = {}
    for _, d in ipairs(snapshotDescendants(workspace)) do
        if d:IsA("BasePart") then
            local ok, name, cat = pcall(classify, d)
            local c = ok and cat and CATEGORIES[cat]
            if c and cat ~= "NPC" and c.enabled and name ~= "Child" and not isExcluded(d) then
                local m = d:FindFirstAncestorOfClass("Model")
                if not (m and m:FindFirstChildOfClass("Humanoid")) then
                    local pos, dup = d.Position, false
                    for _, e in ipairs(list) do
                        local dd = (e.pos - pos).Magnitude
                        if (e.name == name and dd < 3) or (e.cat == cat and dd < 1) then dup = true break end
                    end
                    if not dup then
                        list[#list + 1] = { name = name, cat = cat, pos = pos, dist = (pos - myP).Magnitude }
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

local function tpNearestItem()
    local list = scanItems()
    local enemies = FH.safeTP and FH.enemyPositions() or {}
    local skipped = false
    for _, e in ipairs(list) do
        if e.dist > 8 then
            if FH.minEnemyDist(e.pos, enemies) >= FH.safeRadius then
                teleportTo(e.pos + TP_UP)
                notify(L("n_tpto", e.name))
                return
            end
            skipped = true
        end
    end
    notify(L(skipped and "n_noitem_safe" or "n_noitem"))
end

-- ---------- HIDING SPOTS ("Hide" prompt) ----------
local function hideOwner(prompt)
    local cur = prompt.Parent
    while cur and cur ~= workspace do
        local ln = string.lower(cur.Name)
        if cur:IsA("Model") and (string.find(ln, "hide", 1, true) or string.find(ln, "tansu", 1, true)
            or string.find(ln, "closet", 1, true) or string.find(ln, "locker", 1, true)) then
            return cur
        end
        cur = cur.Parent
    end
    return prompt.Parent
end

local function scanHides(fast)
    local hrp = getHRP()
    local myP = hrp and hrp.Position or Vector3.zero
    local list, n = {}, 0
    for _, d in ipairs(snapshotDescendants(workspace, fast)) do
        n = n + 1
        if not fast and n % 2500 == 0 then task.wait() end
        if d:IsA("ProximityPrompt") and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
            local txt = string.lower((d.ActionText or "") .. " " .. (d.ObjectText or ""))
            if string.find(txt, "hide", 1, true) then
                local owner = hideOwner(d)
                local occupied = false
                local hp = owner:FindFirstChild("HidingPlayer")
                if hp and hp:IsA("ObjectValue") and hp.Value ~= nil then occupied = true end
                if not occupied and not string.find(string.lower(owner.Name), "broken", 1, true)
                    and not isNPCExcluded(owner) then
                    local pos = d.Parent.Position
                    list[#list + 1] = { prompt = d, owner = owner, pos = pos, dist = (pos - myP).Magnitude, copy = copyTag(owner) }
                end
            end
        end
    end
    list = autoCopyFilter(list)
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

-- Pick a valid hiding spot. farthest=true -> the one farthest from Peta (used by Auto Hide);
-- otherwise the nearest one to me that is still outside the safe radius around Peta.
function FH.pickHide(list, enemies, farthest)
    local hrp = getHRP()
    local myP = hrp and hrp.Position or Vector3.zero
    local bestSafe, bestSafeD, bestFar, farD = nil, math.huge, nil, -1
    for _, e in ipairs(list) do
        local valid = e.prompt and e.prompt.Parent and e.prompt.Enabled
        if valid and e.owner then
            if not e.owner.Parent then
                valid = false
            else
                local hp = e.owner:FindFirstChild("HidingPlayer")
                if hp and hp:IsA("ObjectValue") and hp.Value ~= nil then valid = false end
            end
        end
        if valid then
            local ed = FH.minEnemyDist(e.pos, enemies)
            if ed > farD then farD, bestFar = ed, e end
            local md = (e.pos - myP).Magnitude
            if ed >= FH.safeRadius and md < bestSafeD then bestSafeD, bestSafe = md, e end
        end
    end
    if farthest and farD ~= math.huge then return bestFar end
    return bestSafe or bestFar
end

function FH.hideAt(e)
    teleportTo(e.pos + Vector3.new(0, 2, 0))
    if fireproximityprompt and e.prompt.Parent then
        task.wait(0.3)
        pcall(fireproximityprompt, e.prompt)
    end
end

local function tpNearestHide()
    local list = scanHides()
    local enemies = FH.safeTP and FH.enemyPositions() or {}
    local e = FH.pickHide(list, enemies, false)
    if not e then notify(L("n_nohide")) return end
    notify(L("n_tphide"))
    FH.hideAt(e)
end

-- ---------- ROOM (RoomA, RoomB...) ----------
local function isRoomModel(inst)
    if not inst:IsA("Model") then return false end
    local lower = string.lower(inst.Name)
    if lower == "rooms" then return false end
    if not (string.match(lower, "^room[_ %-]?%a?%d*$") or string.match(lower, "^area[_ %-]?%a?%d*$")) then
        return false
    end
    return not inst:FindFirstChildOfClass("Humanoid") and not isNPCExcluded(inst)
end

local function scanRooms()
    local list = {}
    for _, d in ipairs(snapshotDescendants(workspace)) do
        if d.Parent and isRoomModel(d) then
            -- the full-model bounding box is often off -> use the Area / Prim part as the room region
            local part = d:FindFirstChild("Area") or d:FindFirstChild("Prim")
            local pos = (part and part:IsA("BasePart")) and part.Position or d:GetPivot().Position
            list[#list + 1] = {
                name = d.Name, pos = pos, part = part, inst = d, copy = copyTag(d),
            }
        end
    end
    list = autoCopyFilter(list)
    table.sort(list, function(a, b) return a.name < b.name end)
    local count = {}
    for _, e in ipairs(list) do
        count[e.name] = (count[e.name] or 0) + 1
        e.label = count[e.name] > 1 and (e.name .. " #" .. count[e.name]) or e.name
    end
    return list
end

local tpRooms, roomSig, roomsSilent = {}, "", false
local ddRooms

local function refreshRooms()
    local list = scanRooms()
    local labels = {}
    for _, e in ipairs(list) do labels[#labels + 1] = e.label end
    local sig = table.concat(labels, ",")
    tpRooms = list
    if sig == roomSig then return end
    roomSig = sig
    if ddRooms then
        roomsSilent = true
        pcall(function() ddRooms:Refresh(#labels > 0 and labels or { L("dd_noroom") }, true) end)
        roomsSilent = false
    end
end

local function tpToRoom(label)
    if roomsSilent then return end
    local e
    for _, r in ipairs(tpRooms) do
        if r.label == label then e = r break end
    end
    if not e then notify(L("n_pickroom")) return end
    local pos = (e.part and e.part.Parent) and e.part.Position or e.pos
    if FH.safeTP and FH.minEnemyDist(pos, FH.enemyPositions()) < FH.safeRadius then
        notify(L("n_room_danger"))
        return
    end
    teleportTo(pos + TP_UP)          -- go to the middle of the room first (lets the map stream in), then drop to the floor
    task.wait(0.4)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local ex = {}
    if LocalPlayer.Character then ex[#ex + 1] = LocalPlayer.Character end
    if e.part then ex[#ex + 1] = e.part end
    local area = e.inst and e.inst:FindFirstChild("EventArea")
    if area then ex[#ex + 1] = area end
    params.FilterDescendantsInstances = ex
    local hit = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -40, 0), params)
    if hit then teleportTo(hit.Position + Vector3.new(0, 3.5, 0)) end
    notify(L("n_tpto", e.label))
end

-- Rooms are only rescanned when a room model actually appears / disappears.
local roomsDirty = true
workspace.DescendantAdded:Connect(function(d)
    if d:IsA("Model") and isRoomModel(d) then roomsDirty = true end
end)
workspace.DescendantRemoving:Connect(function(d)
    if d:IsA("Model") and isRoomModel(d) then roomsDirty = true end
end)

task.spawn(function()
    task.wait(3)
    while true do
        if roomsDirty then
            roomsDirty = false
            pcall(refreshRooms)
        end
        task.wait(2)
    end
end)

-- ==========================================
-- 7. FULLBRIGHT / ANTI-AFK / AUTO HIDE
-- ==========================================
do
    local Lighting = game:GetService("Lighting")
    local props = { "FogEnd", "Ambient", "OutdoorAmbient" }
    local orig, fbConn
    FH.fbLevel = 65 -- ambient light added to dark areas (Low 65 / Medium 105 / High 145)

    -- Gentle on purpose: we only lift the shadows (Ambient) and remove fog. Brightness,
    -- time of day, sun and shadows are left alone, so nothing gets blinding.
    function FH.setFullbright(on)
        if fbConn then fbConn:Disconnect() fbConn = nil end
        if on then
            if not orig then
                orig = { atmo = {} }
                for _, p in ipairs(props) do orig[p] = Lighting[p] end
            end
            fbConn = RunService.Heartbeat:Connect(function()
                local v = FH.fbLevel
                local light = Color3.fromRGB(v, v, v)
                Lighting.FogEnd = 1e6
                Lighting.Ambient = light
                Lighting.OutdoorAmbient = light
                for _, c in ipairs(Lighting:GetChildren()) do
                    if c:IsA("Atmosphere") then
                        if not orig.atmo[c] then orig.atmo[c] = { c.Density, c.Haze } end
                        c.Density, c.Haze = 0, 0
                    end
                end
            end)
        elseif orig then
            for _, p in ipairs(props) do pcall(function() Lighting[p] = orig[p] end) end
            for c, v in pairs(orig.atmo) do pcall(function() c.Density, c.Haze = v[1], v[2] end) end
            orig = nil
        end
    end
end

do
    local VirtualUser = game:GetService("VirtualUser")
    local afkConn

    function FH.setAntiAFK(on)
        if afkConn then afkConn:Disconnect() afkConn = nil end
        if on then
            afkConn = LocalPlayer.Idled:Connect(function()
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
            end)
        end
    end
end

-- Auto Hide: when Peta comes within FH.dangerDist, teleport to the hiding spot that is
-- FARTHEST from every enemy and press "Hide". The spot list is cached in the background so
-- the reaction is instant (no workspace scan at the moment of danger).
do
    local cache = {}
    local armed, nextTry = true, 0

    task.spawn(function()
        while true do
            if FH.autoHide then
                local ok, res = pcall(scanHides)
                if ok and res then cache = res end
                task.wait(4)
            else
                task.wait(1)
            end
        end
    end)

    LocalPlayer.CharacterAdded:Connect(function() armed = true end)

    task.spawn(function()
        while true do
            task.wait(0.2)
            if FH.autoHide then
                local hrp = getHRP()
                if hrp then
                    local enemies = FH.enemyPositions()
                    local d = FH.minEnemyDist(hrp.Position, enemies)
                    if not armed then
                        -- stay put while hidden; re-arm once Peta has walked away
                        if d > FH.dangerDist + 25 then armed = true end
                    elseif d <= FH.dangerDist and tick() >= nextTry then
                        local e = FH.pickHide(cache, enemies, true)
                        if not e then
                            local ok, fresh = pcall(scanHides, true)
                            if ok and fresh then
                                cache = fresh
                                e = FH.pickHide(fresh, enemies, true)
                            end
                        end
                        if e then
                            armed = false
                            notify(L("n_autohide"))
                            FH.hideAt(e)
                        else
                            nextTry = tick() + 2
                            notify(L("n_nohide"))
                        end
                    end
                end
            end
        end
    end)
end

-- ==========================================
-- ORION UI
-- ==========================================

-- --- TAB MAIN ---
Tabs.Main:AddSection({ Name = L("sec_player") })

Tabs.Main:AddToggle({
    Name = L("tg_grab"),
    Default = false,
    Callback = function(state)
        setAuraMode(state)
    end
})

Tabs.Main:AddToggle({
    Name = L("tg_speed"),
    Default = false,
    Callback = function(state)
        setSpeedMode(state)
    end
})

Tabs.Main:AddToggle({
    Name = L("tg_noclip"),
    Default = false,
    Callback = function(state)
        setNoclipMode(state)
    end
})

Tabs.Main:AddToggle({
    Name = L("tg_slim"),
    Default = false,
    Callback = function(state)
        setSlimMode(state)
    end
})

Tabs.Main:AddSection({ Name = L("sec_survival") })

Tabs.Main:AddToggle({
    Name = L("tg_autohide"),
    Default = false,
    Callback = function(state)
        FH.autoHide = state
    end
})

Tabs.Main:AddSection({ Name = L("sec_misc") })

Tabs.Main:AddToggle({
    Name = L("tg_fullbright"),
    Default = false,
    Callback = function(state)
        FH.setFullbright(state)
    end
})

do
    local levels = { [L("fb_low")] = 65, [L("fb_mid")] = 105, [L("fb_high")] = 145 }
    Tabs.Main:AddDropdown({
        Name = L("dd_fb"),
        Default = L("fb_low"),
        Options = { L("fb_low"), L("fb_mid"), L("fb_high") },
        Callback = function(v)
            FH.fbLevel = levels[v] or 65
        end
    })
end

Tabs.Main:AddToggle({
    Name = L("tg_afk"),
    Default = true,
    Callback = function(state)
        FH.setAntiAFK(state)
    end
})
FH.setAntiAFK(true) -- make sure it is active from the start (matches the toggle default)

-- --- TAB ESP ---
Tabs.ESP:AddSection({ Name = L("sec_visuals") })

Tabs.ESP:AddToggle({
    Name = L("tg_esp"),
    Default = false,
    Callback = function(state)
        setESPMode(state)
    end
})

Tabs.ESP:AddSection({ Name = L("sec_cats") })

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

Tabs.ESP:AddSection({ Name = L("sec_xray") })

Tabs.ESP:AddToggle({
    Name = L("tg_xray"),
    Default = false,
    Callback = function(state)
        setXrayMode(state)
    end
})

Tabs.ESP:AddToggle({
    Name = L("tg_tracers"),
    Default = true,
    Callback = function(state)
        xrayTracers = state
    end
})

Tabs.ESP:AddToggle({
    Name = L("tg_empty"),
    Default = false,
    Callback = function(state)
        xrayShowEmpty = state
    end
})

Tabs.ESP:AddButton({
    Name = L("btn_xdebug"),
    Callback = function()
        task.spawn(xrayReport)
    end
})

Tabs.ESP:AddParagraph(L("para_chams_t"), L("para_chams"))

-- --- TAB TELEPORT ---
Tabs.Teleport:AddSection({ Name = L("sec_tp") })

Tabs.Teleport:AddToggle({
    Name = L("tg_safetp"),
    Default = true,
    Callback = function(state)
        FH.safeTP = state
    end
})

Tabs.Teleport:AddButton({
    Name = L("btn_tp_item"),
    Callback = function() task.spawn(tpNearestItem) end
})

Tabs.Teleport:AddButton({
    Name = L("btn_tp_hide"),
    Callback = function() task.spawn(tpNearestHide) end
})

ddRooms = Tabs.Teleport:AddDropdown({
    Name = L("dd_room"),
    Default = L("dd_scanning"),
    Options = { L("dd_scanning") },
    Callback = function(v)
        task.spawn(tpToRoom, v)
    end
})

Tabs.Teleport:AddParagraph(L("para_tp_t"), L("para_tp"))

-- --- TAB INFO & CREDITS ---
Tabs.Credits:AddSection({ Name = L("sec_info") })

Tabs.Credits:AddParagraph(L("para_info_t"), L("para_info"))

Tabs.Credits:AddButton({
    Name = L("btn_notif"),
    Callback = function()
        OrionLib:MakeNotification({
            Name = "FuckHub",
            Content = L("notif_ok"),
            Image = ICON,
            Time = 5
        })
    end
})

OrionLib:Init()

-- ==========================================
-- MENU TOGGLE BUTTON (shown while the menu is closed)
-- ==========================================
task.spawn(function()
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")

    -- Locate the Orion GUI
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

    -- Locate the main window (largest visible Frame) - wait for the intro to finish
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
            fit.Name = "FuckHubFit"
            fit.Scale = 1
            fit.Parent = mainWindow
        end
        local kOrig = fit.Scale
        local U = mainWindow.AbsoluteSize / fit.Scale -- window size at scale 1 (refreshed after the intro)

        -- ---- MOVE: handle right on the title ("FuckHub | PetaPeta"); min / close stay clickable ----
        local mover = Instance.new("TextButton")
        mover.Name = "FuckHubMove"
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
        grip.Name = "FuckHubResize"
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
    pcall(notify, okWin and "UI v5 loaded: drag the title (FuckHub) to move, drag the bottom-right corner to resize."
        or ("Window tools error: " .. tostring(errWin)))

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

    -- default spot: left edge, vertically centred (drag it anywhere; it remembers where you left it)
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

    -- thin black border
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(0, 0, 0)
    stroke.Transparency = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = pill

    -- Download the image from the GitHub link (or fall back to a Roblox asset ID)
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
    icon.Size = UDim2.new(1, -6, 1, -6)
    icon.Image = avatarImage
    icon.ScaleType = Enum.ScaleType.Crop
    icon.ImageTransparency = 1
    icon.Parent = pill
    Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

    -- Image border (sits on top of the avatar image)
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

    -- ===== Show / hide animation =====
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

    -- ===== Hover / press =====
    local small = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    hit.MouseEnter:Connect(function()
        tw(scale, { Scale = 1.06 }, small)
        tw(pill, { BackgroundTransparency = 0.05 }, small)
    end)
    hit.MouseLeave:Connect(function()
        tw(scale, { Scale = 1 }, small)
        tw(pill, { BackgroundTransparency = 0.15 }, small)
    end)

    -- ===== Drag & click =====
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
                homePos = pill.Position
            end
        end
    end)

    -- ===== Sync with the Orion window state =====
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
