-- language: Lua, file: dump_scanner_delta.lua, target: Delta (mobile) + mọi executor
-- Soft-fail file system: thiếu writefile → in console + copy clipboard
-- Thiếu isfile/makefolder/getworkspace → tự fallback

local genv = (getgenv and getgenv()) or _G
if genv.__DUMP_CLEANUP then pcall(genv.__DUMP_CLEANUP) end

-- ============================================================
-- FALLBACK FILE SYSTEM
-- ============================================================
local FS = {
    can_write = type(writefile) == "function",
    can_read  = type(readfile)  == "function",
    can_mkdir = type(makefolder) == "function",
    can_isfile= type(isfile)    == "function",
    can_isfolder = type(isfolder) == "function",
    ws = "",
}

if type(getworkspace) == "function" then
    local ok, p = pcall(getworkspace)
    if ok and type(p) == "string" then FS.ws = p end
end

-- fallback isfile: thử readfile
if not FS.can_isfile and FS.can_read then
    isfile = function(path)
        local ok = pcall(readfile, path)
        return ok
    end
    FS.can_isfile = true
end

-- fallback isfolder: luôn true (không kiểm tra được)
if not FS.can_isfolder then
    isfolder = function(_) return true end
    FS.can_isfolder = true
end

-- fallback makefolder: bỏ qua
if not FS.can_mkdir then
    makefolder = function(_) end
    FS.can_mkdir = true
end

-- fallback writefile: ghi vào buffer RAM, in console
local RAM_FILES = {}
if not FS.can_write then
    writefile = function(path, data)
        RAM_FILES[path] = data
        print("[DUMP][RAM] " .. path .. " (" .. #tostring(data) .. " bytes)")
    end
    FS.can_write = true
end

-- fallback readfile: đọc từ RAM nếu có
if not FS.can_read then
    readfile = function(path)
        return RAM_FILES[path] or ""
    end
    FS.can_read = true
end

local Players          = game:GetService("Players")
local HttpService      = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local cloneref         = cloneref or function(x) return x end
local CoreGui          = cloneref(game:GetService("CoreGui"))
local RepStorage       = game:GetService("ReplicatedStorage")
local RepFirst         = game:GetService("ReplicatedFirst")
local LP               = Players.LocalPlayer or Players.PlayerAdded:Wait()

local CONFIG = {
    RootFolder      = "DUMP",
    MaxDepth        = 16,
    MaxAssetsPer    = 100,
    MaxGuiText      = 8000,
    LiveInterval    = 3,
    RuntimeInterval = 30,
    ModuleTimeout   = 4,
    ModuleDepth     = 5,
    ModuleMaxEntries= 6000,
    TryDisableStreaming = true,
    ConsoleOnly     = false,   -- true = không ghi file, chỉ in console + clipboard
}

local ROOT = CONFIG.RootFolder
if FS.can_mkdir and not isfolder(ROOT) then pcall(makefolder, ROOT) end

-- ============================================================
-- STATE
-- ============================================================
local S = {
    mobs = {}, npcs = {}, items = {}, accessories = {},
    prefab = {},
    rooms = {}, hides = {}, prompts = {}, statevals = {}, marks = {},
    promptCount = 0,
    catalogs = {}, remotes = {}, guis = {}, modules = {},
    asset_index = {}, by_class = {}, paths = {}, guiSet = {},
    guiCount = 0, liveLog = {}, scanLog = {},
    live = false, scanning = false, conns = {}, uiOpen = false,
    streamingOriginal = nil,
}

local function log(msg)
    table.insert(S.scanLog, os.date("%H:%M:%S") .. "  " .. msg)
    if #S.scanLog > 300 then table.remove(S.scanLog, 1) end
    if S.ui and S.ui.refreshLog then S.ui.refreshLog() end
end

local function liveLog(msg)
    table.insert(S.liveLog, os.date("%H:%M:%S") .. "  " .. msg)
    log(msg)
end

-- ============================================================
-- HELPERS
-- ============================================================
local function safe(f, ...)
    local ok, r = pcall(f, ...)
    if ok then return r end
end

local function getPath(inst)
    return safe(function() return inst:GetFullName() end) or inst.Name
end

local function isSystem(inst)
    return inst:IsDescendantOf(CoreGui) or inst:IsDescendantOf(cloneref(game:GetService("CorePackages")))
end

local function countKeys(t)
    local n = 0
    for _ in pairs(t) do n += 1 end
    return n
end

local function ser(v, depth, seen, budget)
    budget = budget or { n = 0 }
    local t = typeof(v)
    if t == "string" or t == "boolean" or t == "number" then return v
    elseif t == "Instance" then return "<Instance:" .. getPath(v) .. ">"
    elseif t == "table" then
        if depth <= 0 then return "<depth>" end
        if seen[v] then return "<cycle>" end
        if budget.n > CONFIG.ModuleMaxEntries then return "<budget>" end
        seen[v] = true
        local out = {}
        if #v > 0 then
            for i = 1, #v do
                budget.n += 1
                if budget.n > CONFIG.ModuleMaxEntries then break end
                out[i] = ser(v[i], depth - 1, seen, budget)
            end
        else
            for k, val in pairs(v) do
                budget.n += 1
                if budget.n > CONFIG.ModuleMaxEntries then break end
                out[tostring(k)] = ser(val, depth - 1, seen, budget)
            end
        end
        seen[v] = nil
        return out
    end
    return tostring(v)
end

-- ============================================================
-- SPOT: PHÒNG / TỦ TRỐN (id + vị trí)
-- ============================================================
local function v3(v)
    if not v then return nil end
    return { x = math.floor(v.X * 10 + 0.5) / 10, y = math.floor(v.Y * 10 + 0.5) / 10, z = math.floor(v.Z * 10 + 0.5) / 10 }
end

-- Trả về (tâm, kích thước) của Part / Model / Folder
local function getBounds(inst)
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
            n += 1
            if n >= 300 then break end
        end
    end
    if mn then return (mn + mx) / 2, mx - mn end
    return nil
end

local HIDE_WORDS = { "hide", "hiding", "locker", "closet", "wardrobe", "cabinet",
    "cupboard", "tansu", "oshiire", "kakure", "dresser" }

local function isHideName(lower)
    if lower:find("key", 1, true) or lower:find("tool", 1, true) then return false end
    for _, w in ipairs(HIDE_WORDS) do
        if lower:find(w, 1, true) then return true end
    end
    return false
end

local ROOM_CONTAINER_LIST = { "rooms", "room", "areas", "area", "stages",
    "floors", "zones", "locations", "chapters", "levels" }
local ROOM_CONTAINER_SET = {}
for _, n in ipairs(ROOM_CONTAINER_LIST) do ROOM_CONTAINER_SET[n] = true end

local function isRoomName(lower)
    if lower:find("enemy", 1, true) or lower:find("cutscene", 1, true) or lower:find("key", 1, true) then
        return false
    end
    -- RoomA / Room12 / room_b ... (không nhận "Rooms", "RoomCells", "RoomCloseWalls", "Roomtemplate")
    if lower ~= "rooms" and lower:match("^room[_ %-]?%a?%d*$") then return true end
    if lower:match("^stage[_ %-]?%d*$") then return true end
    if lower:match("^area[_ %-]?%w*$") or lower:match("^zone[_ %-]?%w*$") then return true end
    if lower:match("^floor[_ %-]?%d+$") then return true end
    if lower:match("%wroom$") or lower:match("[_ ]room$") then return true end
    return false
end

local function roomKindOf(inst)
    local c = inst.ClassName
    local isModelLike = (c == "Model" or c == "Folder")
    local lower = inst.Name:lower()
    -- hide (tủ trốn): Model hoặc Part; Part con của model-tủ thì bỏ qua (model cha đã đại diện)
    if (c == "Model" or inst:IsA("BasePart")) and isHideName(lower) then
        local p = inst.Parent
        if inst:IsA("BasePart") and p and p:IsA("Model") and isHideName(p.Name:lower()) then
            return nil
        end
        return "hide"
    end
    if isModelLike then
        if isRoomName(lower) then return "room" end
        local p = inst.Parent
        if p and ROOM_CONTAINER_SET[p.Name:lower()] then return "room" end
    elseif inst:IsA("BasePart") then
        local p = inst.Parent
        if p and ROOM_CONTAINER_SET[p.Name:lower()] then return "room" end
    end
    return nil
end

local ID_KEYS = { "id", "room", "index", "number", "stage", "num", "order" }
local function isIdKey(k)
    k = tostring(k):lower()
    for _, w in ipairs(ID_KEYS) do
        if k:find(w, 1, true) then return true end
    end
    return false
end

local DOOR_WORDS = { "door", "gate", "fusuma", "shoji", "entrance", "exit" }

local function spotRecord(inst, kind)
    local center, size
    if kind == "room" then
        -- bounding box của cả model hay bị lệch (có part nằm xa) -> ưu tiên part "Area"/"Prim"
        local area = inst:FindFirstChild("Area") or inst:FindFirstChild("Prim")
        if area and area:IsA("BasePart") then center, size = area.Position, area.Size end
    end
    if not center then center, size = getBounds(inst) end
    local attrs, idHints = {}, {}
    for k, v in pairs(inst:GetAttributes()) do
        attrs[k] = ser(v, 2, {}, { n = 0 })
        if isIdKey(k) then idHints["@" .. k] = attrs[k] end
    end
    local values = {}
    for _, ch in ipairs(inst:GetChildren()) do
        if ch:IsA("ValueBase") then
            local val = ser(safe(function() return ch.Value end), 2, {}, { n = 0 })
            values[ch.Name] = val
            if isIdKey(ch.Name) then idHints[ch.Name] = val end
        end
    end
    -- id đoán từ tên: Room12 / Stage_3 -> 12 / 3
    local nameNum = inst.Name:match("(%d+)")
    local idGuess = inst.Name:match("^[Rr]oom[_ %-]?(%w+)$")   -- RoomA -> "A"
    if idGuess == nil then
        for _, v in pairs(idHints) do
            if type(v) == "number" or type(v) == "string" then idGuess = v; break end
        end
    end
    if idGuess == nil and nameNum then idGuess = tonumber(nameNum) end

    local children, doors = {}, {}
    for i, ch in ipairs(inst:GetChildren()) do
        if i <= 40 then children[#children + 1] = ch.Name .. ":" .. ch.ClassName end
    end
    if kind == "room" then
        for _, d in ipairs(inst:GetDescendants()) do
            if #doors >= 12 then break end
            local ln = d.Name:lower()
            for _, w in ipairs(DOOR_WORDS) do
                if ln:find(w, 1, true) and (d:IsA("BasePart") or d:IsA("Model")) then
                    local dc = getBounds(d)
                    doors[#doors + 1] = { name = d.Name, path = getPath(d), pos = v3(dc) }
                    break
                end
            end
        end
    end
    return {
        name = inst.Name, class = inst.ClassName, path = getPath(inst), kind = kind,
        count = 1, id = idGuess, idHints = idHints,
        pos = v3(center), size = v3(size),
        inWorkspace = inst:IsDescendantOf(game:GetService("Workspace")),
        attributes = attrs, values = values, children = children, doors = doors,
    }
end

local function routeSpot(kind, inst, extra)
    local bucket = (kind == "room") and S.rooms or S.hides
    local path = getPath(inst)
    local rec = bucket[path]
    local isNew = false
    if rec then
        rec.count += 1
    else
        rec = spotRecord(inst, kind)
        bucket[path] = rec
        isNew = true
    end
    if extra then for k, v in pairs(extra) do rec[k] = v end end
    return isNew
end

-- ============================================================
-- ASSET
-- ============================================================
local ASSET_PROPS = {
    MeshPart = { "MeshId", "TextureID" },
    SpecialMesh = { "MeshId", "TextureId" },
    Decal = { "Texture" }, Texture = { "Texture" },
    Animation = { "AnimationId" }, Sound = { "SoundId" },
    Tool = { "TextureId" },
    Shirt = { "ShirtTemplate" }, Pants = { "PantsTemplate" },
    ImageLabel = { "Image" }, ImageButton = { "Image" },
    SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
    ParticleEmitter = { "Texture" }, Beam = { "Texture" }, Trail = { "Texture" },
    Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" },
    VideoFrame = { "Video" },
}

local function extractAssets(root, cap)
    cap = cap or CONFIG.MaxAssetsPer
    local out = {}
    local function check(inst)
        if #out >= cap then return end
        local props = ASSET_PROPS[inst.ClassName]
        if not props then return end
        for _, p in ipairs(props) do
            local val = safe(function() return inst[p] end)
            if type(val) == "string" and val ~= "" then
                out[#out + 1] = {
                    class = inst.ClassName, name = inst.Name,
                    prop = p, id = val, path = getPath(inst),
                }
            end
        end
    end
    check(root)
    if #out < cap then
        for _, d in ipairs(root:GetDescendants()) do
            if #out >= cap then break end
            check(d)
        end
    end
    return out
end

local function indexAsset(assetList, holderPath)
    for _, a in ipairs(assetList) do
        local rec = S.asset_index[a.id]
        if not rec then
            rec = { id = a.id, class = a.class, prop = a.prop, holders = {} }
            S.asset_index[a.id] = rec
        end
        if #rec.holders < 50 then
            rec.holders[#rec.holders + 1] = holderPath .. "/" .. a.name
        end
    end
end

-- ============================================================
-- CLASSIFY
-- ============================================================
local function toSet(list)
    local s = {}
    for _, v in ipairs(list) do s[v:lower()] = true end
    return s
end

local MOB_SET = toSet({ "enemies","enemy","mobs","mob","monsters","monster","creeps","bosses","boss","hostile" })
local NPC_SET = toSet({ "npcs","npc","vendors","vendor","shopkeepers","questgivers","quest","dialog","dialogues" })
local ITEM_SET= toSet({ "items","item","weapons","weapon","tools","tool","loot","drops","drop","gear","consumables" })
local ACC_SET = toSet({ "accessories","accessory","hats","hat","hair","faces","face","skins","skin" })
local CAT_SET = toSet({ "catalog","catalogs","shop","store","pets","eggs","fruits","swords","auras" })

local function folderHint(inst)
    local cur = inst.Parent
    for _ = 1, CONFIG.MaxDepth do
        if not cur or cur == game then return nil end
        local n = cur.Name:lower()
        if MOB_SET[n] then return "mob" end
        if NPC_SET[n] then return "npc" end
        if ITEM_SET[n] then return "item" end
        if ACC_SET[n] then return "accessory" end
        if CAT_SET[n] then return "catalog" end
        cur = cur.Parent
    end
end

local function classify(inst, inWorkspace)
    local hint = folderHint(inst)
    if hint then return hint end
    local c = inst.ClassName
    if c == "Accessory" then return "accessory" end
    if c == "Tool" then return "item" end
    if inst:IsA("Model") then
        local hum = inst:FindFirstChildOfClass("Humanoid")
        if hum then
            local interactive = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
                or inst:FindFirstChildWhichIsA("ClickDetector", true)
                or inst:FindFirstChildWhichIsA("Dialog", true)
                or inst:FindFirstChildWhichIsA("DialogChoice", true)
            return interactive and "npc" or "mob"
        end
        local hasMesh = false
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("MeshPart") or d:IsA("SpecialMesh") or d:IsA("BasePart") then
                hasMesh = true; break
            end
        end
        if hasMesh then
            return inWorkspace and nil or "prefab"
        end
    end
    return nil
end

-- ============================================================
-- RECORD
-- ============================================================
local function buildRecord(inst, kind)
    local path = getPath(inst)
    if S.paths[path] then S.paths[path].count += 1; return false end
    local hum = inst:FindFirstChildOfClass("Humanoid")
    local assets = extractAssets(inst)
    local attrs = {}
    for k, v in pairs(inst:GetAttributes()) do attrs[k] = ser(v, 2, {}, { n = 0 }) end
    local values = {}
    for _, c in ipairs(inst:GetChildren()) do
        if c:IsA("ValueBase") then
            values[c.Name] = ser(safe(function() return c.Value end), 2, {}, { n = 0 })
        end
    end
    local rec = {
        name = inst.Name, class = inst.ClassName, path = path,
        kind = kind, count = 1,
        displayName = hum and hum.DisplayName or nil,
        health = hum and hum.Health or inst:GetAttribute("health"),
        maxHealth = hum and hum.MaxHealth or inst:GetAttribute("maxHealth"),
        walkSpeed = hum and hum.WalkSpeed or inst:GetAttribute("walkSpeed"),
        attributes = attrs, values = values, assets = assets,
    }
    S.paths[path] = rec
    S.by_class[inst.ClassName] = (S.by_class[inst.ClassName] or 0) + 1
    indexAsset(assets, path)
    return true
end

local BUCKET_MAP = {
    mob = "mobs", npc = "npcs", item = "items", accessory = "accessories",
    prefab = "prefab", catalog = "catalogs",
}

local function route(kind, inst)
    local bucketName = BUCKET_MAP[kind]
    if not bucketName then return false end
    local bucket = S[bucketName]
    local path = getPath(inst)
    if bucket[path] then bucket[path].count += 1; return false end
    local isNew = buildRecord(inst, kind)
    if isNew then bucket[path] = S.paths[path] end
    return isNew
end

-- ============================================================
-- PROCESS
-- ============================================================
local processed = setmetatable({}, { __mode = "k" })
local REMOTE_CLASSES = { RemoteEvent = true, RemoteFunction = true, UnreliableRemoteEvent = true }

local function processInstance(inst, live)
    if processed[inst] or isSystem(inst) then return end
    local c = inst.ClassName
    if c == "Humanoid" then
        local m = inst.Parent
        if m and m:IsA("Model") then processInstance(m, live) end
        return
    end
    if REMOTE_CLASSES[c] then
        processed[inst] = true
        local path = getPath(inst)
        if not S.remotes[path] then
            S.remotes[path] = { name = inst.Name, class = c, path = path }
            if live then liveLog("REMOTE: " .. path) end
        end
        return
    end
    if (c == "Folder" or c == "Configuration") and CAT_SET[inst.Name:lower()] then
        processed[inst] = true
        local path = getPath(inst)
        if not S.catalogs[path] then
            local children = {}
            for i, ch in ipairs(inst:GetChildren()) do
                if i > 1000 then break end
                children[#children + 1] = { name = ch.Name, class = ch.ClassName }
            end
            S.catalogs[path] = { name = inst.Name, path = path, count = #children, children = children }
            if live then liveLog("CATALOG: " .. path) end
        end
        return
    end
    -- ProximityPrompt: ghi lại mọi prompt (cửa, tủ trốn, nhặt đồ...) + phát hiện tủ trốn
    if c == "ProximityPrompt" then
        processed[inst] = true
        local host = inst.Parent
        local action = safe(function() return inst.ActionText end) or ""
        local object = safe(function() return inst.ObjectText end) or ""
        local hostPos
        if host and host:IsA("BasePart") then hostPos = host.Position
        elseif host and host:IsA("Model") then hostPos = safe(function() return host:GetPivot().Position end) end
        local path = getPath(inst)
        if not S.prompts[path] and S.promptCount < 4000 then
            S.promptCount += 1
            S.prompts[path] = {
                path = path, action = action, object = object,
                hold = safe(function() return inst.HoldDuration end),
                maxDist = safe(function() return inst.MaxActivationDistance end),
                host = host and host.Name or nil, hostClass = host and host.ClassName or nil,
                pos = v3(hostPos),
            }
        end
        local txt = (action .. " " .. object):lower()
        if txt:find("hide", 1, true) or txt:find("hiding", 1, true) or txt:find("locker", 1, true)
            or txt:find("closet", 1, true) then
            local target = host
            if host and host:IsA("BasePart") then
                local m = host:FindFirstAncestorOfClass("Model")
                if m then target = m end
            end
            if target and routeSpot("hide", target, {
                prompt = { action = action, object = object, path = path },
            }) and live then
                liveLog("HIDE(prompt): " .. target.Name)
            end
        end
        return
    end
    -- Value liên quan phòng / stage / vị trí hiện tại
    if inst:IsA("ValueBase") then
        local ln = inst.Name:lower()
        if ln:find("room", 1, true) or ln:find("stage", 1, true) or ln:find("floor", 1, true)
            or ln:find("area", 1, true) or ln:find("zone", 1, true) or ln:find("location", 1, true)
            or ln:find("chapter", 1, true) then
            processed[inst] = true
            local path = getPath(inst)
            S.statevals[path] = { class = c, value = ser(safe(function() return inst.Value end), 2, {}, { n = 0 }) }
        end
        return
    end
    if c == "TextLabel" or c == "TextButton" or c == "TextBox" then
        local text = safe(function() return inst.Text end)
        if type(text) == "string" then
            text = text:gsub("<[^>]+>", ""):gsub("^%s+", ""):gsub("%s+$", "")
            if text ~= "" and #text <= 300 then
                local path = getPath(inst)
                local key = path .. "\0" .. text
                if not S.guiSet[key] and S.guiCount < CONFIG.MaxGuiText then
                    S.guiSet[key] = true; S.guiCount += 1
                    S.guis[path] = { path = path, text = text, class = c }
                end
            end
        end
        return
    end
    local inWorkspace = inst:IsDescendantOf(game:GetService("Workspace"))
    -- phòng / tủ trốn
    local spot = roomKindOf(inst)
    if spot then
        processed[inst] = true
        if routeSpot(spot, inst) and live then
            liveLog(("%s: %s"):format(spot:upper(), inst.Name))
        end
        return
    end
    local kind = classify(inst, inWorkspace)
    if kind then
        processed[inst] = true
        if route(kind, inst) and live then
            liveLog(("%s: %s"):format(kind:upper(), inst.Name))
        end
    end
end

-- ============================================================
-- COLLECT — guard từng nguồn
-- ============================================================
local function collectAll()
    local all, seen = {}, {}
    local function add(root)
        if not root or seen[root] then return end
        seen[root] = true
        all[#all + 1] = root
        for _, d in ipairs(root:GetDescendants()) do
            if not seen[d] then seen[d] = true; all[#all + 1] = d end
        end
    end

    add(game)
    add(LP:FindFirstChildOfClass("PlayerGui"))
    local ps = LP:FindFirstChild("PlayerScripts")
    if ps then add(ps) end
    add(RepStorage); add(RepFirst)
    add(game:GetService("Workspace"))

    if type(getnilinstances) == "function" then
        local ok, list = pcall(getnilinstances)
        if ok and type(list) == "table" then
            for _, v in ipairs(list) do add(v) end
        end
    end
    if type(getloadedmodules) == "function" then
        local ok, mods = pcall(getloadedmodules)
        if ok and type(mods) == "table" then
            for _, m in ipairs(mods) do add(m) end
        end
    end
    if type(getscripts) == "function" then
        local ok, scripts = pcall(getscripts)
        if ok and type(scripts) == "table" then
            for _, s in ipairs(scripts) do add(s) end
        end
    end
    return all
end

-- ============================================================
-- MODULE SCAN
-- ============================================================
local function scanModules(all)
    for _, inst in ipairs(all) do
        if inst:IsA("ModuleScript")
            and (inst:IsDescendantOf(RepStorage) or inst:IsDescendantOf(RepFirst)
                 or not inst.Parent)
            and not isSystem(inst) then
            local path = getPath(inst)
            if not S.modules[path] then
                local done, ok, res = false, nil, nil
                task.spawn(function()
                    ok, res = pcall(require, inst)
                    done = true
                end)
                local t0 = os.clock()
                while not done and os.clock() - t0 < CONFIG.ModuleTimeout do task.wait() end
                if done and ok and type(res) == "table" then
                    S.modules[path] = ser(res, CONFIG.ModuleDepth, {}, { n = 0 })
                elseif done and ok then
                    S.modules[path] = { __type = typeof(res), __value = ser(res, 2, {}, { n = 0 }) }
                elseif done then
                    S.modules[path] = { __error = "require failed" }
                end
            end
        end
    end
end

-- ============================================================
-- STREAMING
-- ============================================================
local function tryDisableStreaming()
    if not CONFIG.TryDisableStreaming then return end
    local ws = game:GetService("Workspace")
    local ok, cur = pcall(function() return ws.StreamingEnabled end)
    if ok and cur == true then
        S.streamingOriginal = true
        pcall(function()
            ws.StreamingEnabled = false
            log("Đã tắt StreamingEnabled.")
        end)
    end
end

local function restoreStreaming()
    if S.streamingOriginal == nil then return end
    local ws = game:GetService("Workspace")
    pcall(function()
        ws.StreamingEnabled = S.streamingOriginal
    end)
    S.streamingOriginal = nil
end

-- ============================================================
-- FULL SCAN
-- ============================================================
local function fullScan()
    if S.scanning then return end
    S.scanning = true
    log("Bắt đầu quét sâu...")
    tryDisableStreaming()
    local ok, err = pcall(function()
        local all = collectAll()
        log(("Tổng %d instance"):format(#all))
        for i, inst in ipairs(all) do
            if not isSystem(inst) then processInstance(inst, false) end
            if i % 500 == 0 then
                task.wait()
                if S.ui and S.ui.refresh then S.ui.refresh() end
            end
        end
        log("Đọc module...")
        scanModules(all)
    end)
    restoreStreaming()
    S.scanning = false
    if ok then
        log(("Xong. Mob %d | NPC %d | Item %d | Acc %d | Prefab %d | Asset %d | GUI %d")
            :format(countKeys(S.mobs), countKeys(S.npcs), countKeys(S.items),
                countKeys(S.accessories), countKeys(S.prefab),
                countKeys(S.asset_index), S.guiCount))
        log(("Phòng %d | Tủ trốn %d | Prompt %d"):format(
            countKeys(S.rooms), countKeys(S.hides), countKeys(S.prompts)))
        if S.ui and S.ui.refresh then S.ui.refresh() end
    else
        log("Lỗi: " .. tostring(err))
    end
end

-- ============================================================
-- LIVE
-- ============================================================
local function scanWorkspaceOnce()
    for _, inst in ipairs(game:GetService("Workspace"):GetDescendants()) do
        processInstance(inst, true)
    end
end

local function startLive()
    if S.live then return end
    S.live = true
    S.conns.live = game.DescendantAdded:Connect(function(inst)
        task.defer(processInstance, inst, true)
    end)
    S.conns.loop = task.spawn(function()
        while S.live do
            local pg = LP:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, d in ipairs(pg:GetDescendants()) do processInstance(d, true) end
            end
            task.wait(CONFIG.LiveInterval)
        end
    end)
    S.conns.runtime = task.spawn(function()
        while S.live do
            scanWorkspaceOnce()
            task.wait(CONFIG.RuntimeInterval)
        end
    end)
    liveLog("LIVE bật.")
end

local function stopLive()
    S.live = false
    for k, c in pairs(S.conns) do
        if k == "live" then pcall(function() c:Disconnect() end)
        else pcall(function() task.cancel(c) end) end
    end
    S.conns = {}
    liveLog("LIVE tắt.")
end

-- ============================================================
-- PLAYER STATE / PHÒNG HIỆN TẠI
-- ============================================================
local function getHRP()
    local ch = LP.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

-- Danh sách phòng gần nhất với vị trí p (chỉ phòng đang có trong workspace)
local function nearestRooms(p, limit)
    local arr = {}
    for _, r in pairs(S.rooms) do
        if r.inWorkspace and r.pos then
            local rp = Vector3.new(r.pos.x, r.pos.y, r.pos.z)
            local inside = false
            if r.size then
                local h = Vector3.new(r.size.x, r.size.y, r.size.z) / 2
                local d = p - rp
                inside = math.abs(d.X) <= h.X and math.abs(d.Y) <= h.Y and math.abs(d.Z) <= h.Z
            end
            arr[#arr + 1] = {
                name = r.name, id = r.id, path = r.path,
                dist = math.floor((p - rp).Magnitude * 10) / 10, inside = inside,
            }
        end
    end
    table.sort(arr, function(a, b)
        if a.inside ~= b.inside then return a.inside end
        return a.dist < b.dist
    end)
    local out = {}
    for i = 1, math.min(limit or 5, #arr) do out[i] = arr[i] end
    return out
end

local function attrsOf(inst)
    local t = {}
    if inst then
        for k, v in pairs(inst:GetAttributes()) do t[k] = ser(v, 2, {}, { n = 0 }) end
    end
    return t
end

local function buildPlayerState()
    local hrp = getHRP()
    local st = {
        player = LP.Name, userId = LP.UserId, placeId = game.PlaceId,
        pos = hrp and v3(hrp.Position) or nil,
        playerAttributes = attrsOf(LP),
        characterAttributes = attrsOf(LP.Character),
        workspaceAttributes = attrsOf(game:GetService("Workspace")),
        repStorageAttributes = attrsOf(RepStorage),
        playerValues = {},
        nearestRooms = hrp and nearestRooms(hrp.Position, 5) or {},
        stateValues = S.statevals,
    }
    local n = 0
    for _, d in ipairs(LP:GetDescendants()) do
        if d:IsA("ValueBase") then
            n += 1
            if n > 200 then break end
            st.playerValues[getPath(d)] = ser(safe(function() return d.Value end), 2, {}, { n = 0 })
        end
    end
    return st
end

local function reportCurrentRoom()
    local hrp = getHRP()
    if not hrp then log("Chưa có nhân vật."); return end
    local near = nearestRooms(hrp.Position, 3)
    if #near == 0 then
        log("Chưa có phòng nào trong dữ liệu. Bấm 'Quét sâu' / bật Live trước.")
        return
    end
    for i, r in ipairs(near) do
        local line = ("%d) %s | id=%s | %s%s"):format(i, r.name, tostring(r.id), r.dist .. "m", r.inside and " | TRONG PHÒNG" or "")
        log(line)
        print("[DUMP][ROOM] " .. line .. " | " .. r.path)
    end
    local pa = attrsOf(LP)
    local ca = attrsOf(LP.Character)
    for k, v in pairs(pa) do log("LP@" .. k .. "=" .. tostring(v)) end
    for k, v in pairs(ca) do log("Char@" .. k .. "=" .. tostring(v)) end
end

local function markHere()
    local hrp = getHRP()
    if not hrp then log("Chưa có nhân vật."); return end
    local near = nearestRooms(hrp.Position, 1)
    local mark = {
        index = #S.marks + 1,
        time = os.date("%H:%M:%S"),
        pos = v3(hrp.Position),
        nearestRoom = near[1] and near[1].name or nil,
        nearestRoomId = near[1] and near[1].id or nil,
        inside = near[1] and near[1].inside or false,
    }
    S.marks[#S.marks + 1] = mark
    log(("Đã đánh dấu #%d (%s) gần phòng: %s"):format(mark.index,
        ("%.0f,%.0f,%.0f"):format(mark.pos.x, mark.pos.y, mark.pos.z), tostring(mark.nearestRoom)))
end

-- ============================================================
-- EXPORT — soft, không crash nếu thiếu hàm
-- ============================================================
local function saveJson(file, data)
    local ok, enc = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then log("Encode fail: " .. file); return end
    if CONFIG.ConsoleOnly then
        print("[DUMP][" .. file .. "] " .. enc)
        return
    end
    local ok2 = pcall(writefile, ROOT .. "/" .. file, enc)
    if not ok2 then log("write fail: " .. file) end
end

local function sortedByPath(bucket)
    local arr = {}
    for _, rec in pairs(bucket) do arr[#arr + 1] = rec end
    table.sort(arr, function(a, b) return tostring(a.path) < tostring(b.path) end)
    return arr
end

local function buildNamesTxt()
    local lines = { "== DUMP ==", "PlaceId: " .. game.PlaceId, "" }
    local function section(title, bucket)
        local arr = sortedByPath(bucket)
        lines[#lines + 1] = ("== %s (%d) =="):format(title, #arr)
        for _, rec in ipairs(arr) do
            local idStr = ""
            if rec.assets and #rec.assets > 0 then
                local ids = {}
                for _, a in ipairs(rec.assets) do ids[#ids + 1] = a.prop .. "=" .. a.id end
                idStr = "  {" .. table.concat(ids, ", ") .. "}"
            end
            lines[#lines + 1] = rec.name .. "  [" .. rec.class .. "]" .. idStr
        end
        lines[#lines + 1] = ""
    end
    section("MOBS", S.mobs)
    section("NPCS", S.npcs)
    section("ITEMS", S.items)
    section("ACCESSORIES", S.accessories)
    section("PREFAB (chưa spawn)", S.prefab)

    local function spotSection(title, bucket)
        local arr = sortedByPath(bucket)
        lines[#lines + 1] = ("== %s (%d) =="):format(title, #arr)
        for _, rec in ipairs(arr) do
            local p = rec.pos and ("%.0f,%.0f,%.0f"):format(rec.pos.x, rec.pos.y, rec.pos.z) or "?"
            local hints = {}
            for k, v in pairs(rec.idHints or {}) do hints[#hints + 1] = k .. "=" .. tostring(v) end
            lines[#lines + 1] = ("%s  [%s]  id=%s  pos=(%s)  ws=%s%s  %s"):format(
                rec.name, rec.class, tostring(rec.id), p, tostring(rec.inWorkspace),
                #hints > 0 and ("  {" .. table.concat(hints, ", ") .. "}") or "", rec.path)
        end
        lines[#lines + 1] = ""
    end
    spotSection("ROOMS (id phòng + vị trí)", S.rooms)
    spotSection("HIDING SPOTS (tủ trốn)", S.hides)

    lines[#lines + 1] = ("== ROOM/STAGE VALUES (%d) =="):format(countKeys(S.statevals))
    for path, v in pairs(S.statevals) do
        lines[#lines + 1] = path .. " = " .. tostring(v.value)
    end
    lines[#lines + 1] = ""

    lines[#lines + 1] = ("== ASSETS (%d) =="):format(countKeys(S.asset_index))
    local assetArr = {}
    for id, rec in pairs(S.asset_index) do assetArr[#assetArr + 1] = rec end
    table.sort(assetArr, function(a, b) return a.id < b.id end)
    for _, a in ipairs(assetArr) do
        lines[#lines + 1] = a.id .. "  [" .. a.class .. "." .. a.prop .. "]  holders=" .. #a.holders
    end
    return table.concat(lines, "\n")
end

local function writeAllInOne()
    local parts = {}
    local function add(fname, data)
        parts[#parts + 1] = "\n" .. string.rep("=", 60) .. "\nFILE: " .. fname .. "\n" .. string.rep("=", 60) .. "\n"
        parts[#parts + 1] = data
    end
    local function dumpJson(fname, tbl)
        local ok, enc = pcall(function() return HttpService:JSONEncode(tbl) end)
        if ok then add(fname, enc) end
    end
    dumpJson("mobs.json", sortedByPath(S.mobs))
    dumpJson("npcs.json", sortedByPath(S.npcs))
    dumpJson("items.json", sortedByPath(S.items))
    dumpJson("accessories.json", sortedByPath(S.accessories))
    dumpJson("prefab.json", sortedByPath(S.prefab))
    dumpJson("rooms.json", sortedByPath(S.rooms))
    dumpJson("hides.json", sortedByPath(S.hides))
    dumpJson("prompts.json", sortedByPath(S.prompts))
    dumpJson("marks.json", S.marks)
    dumpJson("playerstate.json", buildPlayerState())
    dumpJson("asset_index.json", S.asset_index)
    dumpJson("catalogs.json", sortedByPath(S.catalogs))
    dumpJson("remotes.json", sortedByPath(S.remotes))
    dumpJson("guis.json", sortedByPath(S.guis))
    dumpJson("modules.json", S.modules)
    dumpJson("by_class.json", S.by_class)
    local ok, namesData = pcall(function() return readfile(ROOT .. "/names.txt") end)
    if ok and namesData and namesData ~= "" then add("names.txt", namesData) end
    local combined = table.concat(parts, "\n")
    if CONFIG.ConsoleOnly then
        print("[DUMP] ALL.txt " .. #combined .. " bytes")
        if setclipboard then pcall(setclipboard, combined) end
        return
    end
    local ok2 = pcall(writefile, ROOT .. "/ALL.txt", combined)
    if ok2 then log("Đã ghi ALL.txt") else log("ALL.txt write fail — xem console") end
end

local function exportAll()
    log("Xuất file...")
    saveJson("mobs.json", sortedByPath(S.mobs))
    saveJson("npcs.json", sortedByPath(S.npcs))
    saveJson("items.json", sortedByPath(S.items))
    saveJson("accessories.json", sortedByPath(S.accessories))
    saveJson("prefab.json", sortedByPath(S.prefab))
    saveJson("rooms.json", sortedByPath(S.rooms))
    saveJson("hides.json", sortedByPath(S.hides))
    saveJson("prompts.json", sortedByPath(S.prompts))
    saveJson("marks.json", S.marks)
    saveJson("playerstate.json", buildPlayerState())
    saveJson("catalogs.json", sortedByPath(S.catalogs))
    saveJson("remotes.json", sortedByPath(S.remotes))
    saveJson("guis.json", sortedByPath(S.guis))
    saveJson("modules.json", S.modules)
    saveJson("asset_index.json", S.asset_index)
    saveJson("by_class.json", S.by_class)
    pcall(writefile, ROOT .. "/names.txt", buildNamesTxt())
    pcall(writefile, ROOT .. "/live_log.txt", table.concat(S.liveLog, "\n"))
    writeAllInOne()
    log("Xuất xong → " .. ROOT .. "/")
    if S.ui and S.ui.refresh then S.ui.refresh() end
end

local function resetData()
    S.mobs, S.npcs, S.items, S.accessories = {}, {}, {}, {}
    S.prefab, S.catalogs, S.remotes, S.guis, S.modules = {}, {}, {}, {}, {}
    S.asset_index, S.by_class, S.paths = {}, {}, {}
    S.guiSet, S.guiCount = {}, 0
    S.rooms, S.hides, S.prompts, S.statevals, S.promptCount = {}, {}, {}, {}, 0
    -- S.marks được giữ lại (đánh dấu tay không nên mất khi xoá RAM)
    processed = setmetatable({}, { __mode = "k" })
    log("Đã xoá RAM.")
end

local function copyPathToClipboard()
    local p = (FS.ws ~= "" and (FS.ws .. "/") or "") .. ROOT .. "/"
    if setclipboard then pcall(setclipboard, p) end
    log("Path: " .. p)
    print("[DUMP] Path: " .. p)
end

-- ============================================================
-- UI
-- ============================================================
local function cleanup()
    stopLive()
    for _, c in pairs(S.conns) do pcall(function() c:Disconnect() end) end
    if S.ui and S.ui.gui then pcall(function() S.ui.gui:Destroy() end) end
    genv.__DUMP_CLEANUP = nil
end
genv.__DUMP_CLEANUP = cleanup

local function buildUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "DumpScanner"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.IgnoreGuiInset = true
    local ok = pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
        gui.Parent = (gethui and gethui()) or CoreGui
    end)
    if not ok or not gui.Parent then
        local ok2 = pcall(function() gui.Parent = LP:WaitForChild("PlayerGui", 5) end)
        if not ok2 or not gui.Parent then
            -- fallback: parent vào PlayerGui qua FindFirstChild
            local pg = LP:FindFirstChildOfClass("PlayerGui")
            if pg then gui.Parent = pg end
        end
    end
    if not gui.Parent then
        print("[DUMP] Không parent được GUI. Kiểm tra executor.")
        return
    end

    local icon = Instance.new("TextButton")
    icon.Size = UDim2.fromOffset(52, 52)
    icon.Position = UDim2.new(0, 20, 0.5, -26)
    icon.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
    icon.BorderSizePixel = 0
    icon.Text = "D"
    icon.Font = Enum.Font.GothamBold
    icon.TextSize = 22
    icon.TextColor3 = Color3.fromRGB(120, 200, 255)
    icon.Parent = gui
    Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 12)
    local iconStroke = Instance.new("UIStroke", icon)
    iconStroke.Color = Color3.fromRGB(80, 140, 220)
    iconStroke.Thickness = 2

    local panel = Instance.new("Frame")
    panel.Size = UDim2.fromOffset(340, 440)
    panel.Position = UDim2.new(0, 84, 0.5, -220)
    panel.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 34)
    title.BackgroundColor3 = Color3.fromRGB(38, 42, 58)
    title.BorderSizePixel = 0
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextColor3 = Color3.fromRGB(220, 230, 255)
    title.Text = "DUMP · " .. game.PlaceId
    title.Parent = panel
    Instance.new("UICorner", title).CornerRadius = UDim.new(0, 10)

    local dragging, dragStart, startPos
    title.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)

    local function btn(text, x, y, cb, color)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(100, 32)
        b.Position = UDim2.fromOffset(x, y)
        b.BackgroundColor3 = color or Color3.fromRGB(58, 98, 190)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 12
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = text
        b.Parent = panel
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(cb)
        return b
    end

    btn("Quét sâu", 8, 42, function() task.spawn(fullScan) end)
    local liveBtn
    liveBtn = btn("Live: TẮT", 116, 42, function()
        if S.live then stopLive() else startLive() end
        liveBtn.Text = S.live and "Live: BẬT" or "Live: TẮT"
        liveBtn.BackgroundColor3 = S.live and Color3.fromRGB(40, 150, 80) or Color3.fromRGB(58, 98, 190)
    end)
    btn("Xuất DUMP", 224, 42, function() task.spawn(exportAll) end, Color3.fromRGB(150, 90, 40))
    btn("Xoá RAM", 8, 80, resetData)
    btn("Copy path", 116, 80, copyPathToClipboard, Color3.fromRGB(100, 60, 140))
    btn("Đóng", 224, 80, function() panel.Visible = false; S.uiOpen = false end)
    btn("Phòng hiện tại", 8, 118, reportCurrentRoom, Color3.fromRGB(40, 130, 130))
    btn("Đánh dấu vị trí", 116, 118, markHere, Color3.fromRGB(40, 130, 130))
    btn("Quét phòng", 224, 118, function()
        task.spawn(function()
            for _, inst in ipairs(game:GetService("Workspace"):GetDescendants()) do
                processInstance(inst, true)
            end
            log(("Phòng %d | Tủ trốn %d | Prompt %d"):format(
                countKeys(S.rooms), countKeys(S.hides), countKeys(S.prompts)))
            if S.ui and S.ui.refresh then S.ui.refresh() end
        end)
    end, Color3.fromRGB(40, 130, 130))

    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -16, 0, 40)
    status.Position = UDim2.fromOffset(8, 158)
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Gotham
    status.TextSize = 11
    status.TextColor3 = Color3.fromRGB(170, 210, 255)
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = panel

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -16, 1, -208)
    scroll.Position = UDim2.fromOffset(8, 202)
    scroll.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new()
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = panel

    local logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -8, 0, 0)
    logLabel.AutomaticSize = Enum.AutomaticSize.Y
    logLabel.Position = UDim2.fromOffset(4, 2)
    logLabel.BackgroundTransparency = 1
    logLabel.Font = Enum.Font.Code
    logLabel.TextSize = 11
    logLabel.TextColor3 = Color3.fromRGB(200, 205, 215)
    logLabel.TextWrapped = true
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.Parent = scroll

    icon.MouseButton1Click:Connect(function()
        S.uiOpen = not S.uiOpen
        panel.Visible = S.uiOpen
    end)

    S.ui = {
        gui = gui,
        refreshLog = function()
            logLabel.Text = table.concat(S.scanLog, "\n")
            scroll.CanvasPosition = Vector2.new(0, 1e6)
        end,
        refresh = function()
            status.Text = ("M%d | N%d | I%d | A%d | P%d | Room%d | Hide%d\nAs%d | G%d | R%d | Pr%d | Mark%d | FS:%s")
                :format(countKeys(S.mobs), countKeys(S.npcs), countKeys(S.items),
                    countKeys(S.accessories), countKeys(S.prefab),
                    countKeys(S.rooms), countKeys(S.hides),
                    countKeys(S.asset_index), S.guiCount, countKeys(S.remotes),
                    countKeys(S.prompts), #S.marks,
                    FS.can_write and "ok" or "RAM")
            S.ui.refreshLog()
        end,
    }
    S.ui.refresh()
    log("Sẵn sàng. FS=" .. (FS.can_write and "ghi được" or "RAM only"))
end

pcall(buildUI)

print(string.rep("=", 52))
print("[DUMP] Khởi động")
print("[DUMP] writefile: " .. tostring(FS.can_write))
print("[DUMP] workspace: " .. (FS.ws ~= "" and FS.ws or "(không có)"))
print(string.rep("=", 52))