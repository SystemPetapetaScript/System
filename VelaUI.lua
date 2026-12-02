--[[
    VelaUI - small, mobile-friendly UI library for Roblox executors
    ---------------------------------------------------------------
    * macOS-style window (red / yellow / green dots), translucent cards, sidebar tabs
    * Animated background: image, video, sprite-sheet ("GIF") or a list of frames
    * Drag the window by its title bar, resize from the bottom-right grip
    * Red dot = close, yellow dot = minimise (floating button), green dot = maximise / restore
    * Elements: Section, Toggle, Slider, Button, Dropdown, Label  +  Window:Notify()

    ABOUT GIFS
    Roblox cannot play .gif files. Convert your GIF first (free, e.g. ezgif.com), upload the
    result somewhere with a direct link (GitHub raw, Discord CDN, ...) and pick ONE type:

      Type = "Video"   GIF -> WebM (or MP4). Smoothest, needs an executor with getcustomasset.
      Type = "Sheet"   GIF -> Sprite sheet (one PNG, grid of frames). Small and reliable.
      Type = "Frames"  GIF -> list of PNG frames (Urls = { ... }). Works, but many downloads.
      Type = "Image"   plain picture (PNG / JPG), or Id = <rbxassetid> if you uploaded it to Roblox.

    Needs from the executor (for Url backgrounds): writefile, getcustomasset (or getsynasset),
    game:HttpGet. Without them the window still works and shows a gradient background.
]]

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local ContentProvider  = game:GetService("ContentProvider")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Library = { Version = "1.0" }

-- ==========================================================
-- Helpers
-- ==========================================================
local WHITE = Color3.new(1, 1, 1)
local SUB   = Color3.fromRGB(175, 175, 190)

local function tween(obj, t, props)
    TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function corner(obj, r)
    return create("UICorner", { CornerRadius = (r == "full") and UDim.new(1, 0) or UDim.new(0, r) }, obj)
end

local function stroke(obj, color, transparency, thickness)
    return create("UIStroke", {
        Color = color, Transparency = transparency, Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, obj)
end

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function connect(list, signal, fn)
    local c = signal:Connect(fn)
    list[#list + 1] = c
    return c
end

local function getGuiParent()
    local ok, h = pcall(function() return gethui and gethui() end)
    if ok and h then return h end
    local okCore = pcall(function() return CoreGui.Name end)
    if okCore then return CoreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- Generic drag helper (touch + mouse) built on a GuiButton's own InputBegan.
local function makeDraggable(conns, handle, onStart, onMove, onEnd)
    local dragging, dragInput, startPos = false, nil, nil
    connect(conns, handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragInput, startPos = true, input, input.Position
            if onStart then onStart() end
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if onEnd then onEnd() end
                end
            end)
        end
    end)
    connect(conns, UserInputService.InputChanged, function(input)
        if dragging and (input == dragInput
            or input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            onMove(input.Position - startPos)
        end
    end)
end

-- ==========================================================
-- Asset download (for Url backgrounds)
-- ==========================================================
local function hashString(s)
    local h = 5381
    for i = 1, #s do h = (h * 33 + string.byte(s, i)) % 4294967296 end
    return string.format("%x", h)
end

local function fileExt(url, default)
    local clean = string.match(url, "^[^?#]+") or url
    return string.match(clean, "%.(%w+)$") or default
end

local function downloadAsset(url, defaultExt)
    local assetFn = getcustomasset or getsynasset
    if not (writefile and assetFn and url and url ~= "") then return nil end
    local folder = "VelaUI"
    pcall(function()
        if makefolder and isfolder and not isfolder(folder) then makefolder(folder) end
    end)
    local path = folder .. "/" .. hashString(url) .. "." .. fileExt(url, defaultExt)
    local have = false
    pcall(function() have = isfile and isfile(path) end)
    if not have then
        local ok, data = pcall(function() return game:HttpGet(url) end)
        if not ok or type(data) ~= "string" or #data < 32 then return nil end
        if not pcall(writefile, path, data) then return nil end
    end
    local ok, asset = pcall(assetFn, path)
    if ok then return asset end
    return nil
end

-- ==========================================================
-- Window
-- ==========================================================
function Library:CreateWindow(opts)
    opts = opts or {}
    local accent = opts.Accent or Color3.fromRGB(240, 240, 250)
    local conns = {}
    local Window = { Tabs = {}, _conns = conns }

    local parentGui = getGuiParent()
    local old = parentGui:FindFirstChild("VelaUI")
    if old then old:Destroy() end

    local gui = create("ScreenGui", {
        Name = "VelaUI", ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
    })
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
    gui.Parent = parentGui

    local function viewport()
        local s = gui.AbsoluteSize
        if s.X < 50 or s.Y < 50 then s = workspace.CurrentCamera.ViewportSize end
        return s
    end

    local vp0 = viewport()
    local want = opts.Size or Vector2.new(500, 300)
    local W = math.min(want.X, vp0.X * 0.82)
    local H = math.min(want.Y, vp0.Y * 0.8)
    local MIN_W, MIN_H = 340, 210

    local TOP_H, SIDE_W = 36, 112

    -- ---------- main frame ----------
    local main = create("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.fromRGB(14, 14, 20),
        BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true,
    }, gui)
    corner(main, 14)
    stroke(main, WHITE, 0.88, 1)

    -- ---------- background layers (all ZIndex 0, drawn in creation order) ----------
    local fallback = create("Frame", {
        Name = "Fallback", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
        BorderSizePixel = 0, ZIndex = 0,
    }, main)
    create("UIGradient", {
        Rotation = 35,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 22, 70)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(28, 16, 40)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 18)),
        }),
    }, fallback)

    local media = create("Frame", {
        Name = "Media", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0,
    }, main)

    -- dark overlay: darker on the sidebar side, lighter on the right so the art shows through
    local darkness = clamp((opts.Background and opts.Background.Darkness) or 0.42, 0, 0.9)
    local overlay = create("Frame", {
        Name = "Overlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 0,
    }, main)
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1 - clamp(darkness + 0.28, 0, 1)),
            NumberSequenceKeypoint.new(0.4, 1 - darkness),
            NumberSequenceKeypoint.new(1, 1 - clamp(darkness - 0.14, 0.05, 1)),
        }),
    }, overlay)

    local bgToken = 0
    function Window:SetBackground(cfg)
        bgToken += 1
        local token = bgToken
        for _, c in ipairs(media:GetChildren()) do c:Destroy() end
        if not cfg then return end
        local function alive() return token == bgToken and media.Parent ~= nil end
        local kind = string.lower(cfg.Type or "image")

        local function newImage()
            return create("ImageLabel", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
                ScaleType = Enum.ScaleType.Crop, ZIndex = 0,
            }, media)
        end

        if kind == "image" then
            local img = newImage()
            if cfg.Id then
                img.Image = "rbxassetid://" .. tostring(cfg.Id)
            elseif cfg.Url then
                task.spawn(function()
                    local a = downloadAsset(cfg.Url, "png")
                    if a and alive() then img.Image = a else warn("[VelaUI] background image failed to load") end
                end)
            end

        elseif kind == "video" then
            local vid = create("VideoFrame", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
                Looped = true, Volume = 0, ZIndex = 0,
            }, media)
            connect(conns, vid.Ended, function()
                vid.TimePosition = 0
                vid.Playing = true
            end)
            task.spawn(function()
                local a = downloadAsset(cfg.Url, "webm")
                if a and alive() then
                    vid.Video = a
                    vid.Playing = true
                else
                    warn("[VelaUI] background video failed to load")
                end
            end)

        elseif kind == "sheet" then
            local cols, rows = cfg.Columns or 4, cfg.Rows or 4
            local frames = cfg.Frames or (cols * rows)
            local fps = cfg.Fps or 12
            local sheet = cfg.SheetSize or Vector2.new(1024, 1024) -- pixel size of the sheet image
            local cw, ch = sheet.X / cols, sheet.Y / rows
            local img = newImage()
            img.ImageRectSize = Vector2.new(cw, ch)
            task.spawn(function()
                local a = cfg.Id and ("rbxassetid://" .. tostring(cfg.Id)) or downloadAsset(cfg.Url, "png")
                if not a or not alive() then warn("[VelaUI] sprite sheet failed to load") return end
                img.Image = a
                local i = 0
                while alive() do
                    img.ImageRectOffset = Vector2.new((i % cols) * cw, (math.floor(i / cols) % rows) * ch)
                    i = (i + 1) % frames
                    task.wait(1 / fps)
                end
            end)

        elseif kind == "frames" then
            local fps = cfg.Fps or 12
            local img = newImage()
            task.spawn(function()
                local assets = {}
                for _, u in ipairs(cfg.Urls or {}) do
                    if not alive() then return end
                    local a = downloadAsset(u, "png")
                    if a then assets[#assets + 1] = a end
                end
                if #assets == 0 or not alive() then warn("[VelaUI] frames failed to load") return end
                pcall(function() ContentProvider:PreloadAsync(assets) end)
                local i = 1
                while alive() do
                    img.Image = assets[i]
                    i = (i % #assets) + 1
                    task.wait(1 / fps)
                end
            end)
        end
    end

    -- ---------- top bar ----------
    local top = create("Frame", {
        Name = "TopBar", Size = UDim2.new(1, 0, 0, TOP_H), BackgroundTransparency = 1,
    }, main)

    local function trafficDot(color, x)
        local btn = create("TextButton", {
            Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
            Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(x, 7), ZIndex = 3,
        }, top)
        local dot = create("Frame", {
            Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0,
        }, btn)
        corner(dot, "full")
        return btn
    end
    local redBtn    = trafficDot(Color3.fromRGB(255, 95, 86), 8)
    local yellowBtn = trafficDot(Color3.fromRGB(255, 189, 46), 30)
    local greenBtn  = trafficDot(Color3.fromRGB(39, 201, 63), 52)

    create("TextLabel", {
        Text = opts.Title or "VelaUI", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE,
        BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(84, 5), Size = UDim2.new(1, -100, 0, 15),
    }, top)
    create("TextLabel", {
        Text = opts.Subtitle or "", Font = Enum.Font.Code, TextSize = 10, TextColor3 = SUB,
        BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(84, 19), Size = UDim2.new(1, -100, 0, 12),
    }, top)

    -- drag handle: whole title bar except the three dots
    local dragHandle = create("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
        Position = UDim2.fromOffset(78, 0), Size = UDim2.new(1, -78, 1, 0), ZIndex = 2,
    }, top)

    -- ---------- sidebar + content ----------
    create("Frame", {
        Position = UDim2.fromOffset(SIDE_W, TOP_H), Size = UDim2.new(0, 1, 1, -TOP_H - 8),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0,
    }, main)

    local tabList = create("ScrollingFrame", {
        Name = "Tabs", Position = UDim2.fromOffset(0, TOP_H), Size = UDim2.new(0, SIDE_W, 1, -TOP_H),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, main)
    create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
    create("UIPadding", {
        PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
    }, tabList)

    local content = create("Frame", {
        Name = "Content", Position = UDim2.fromOffset(SIDE_W + 1, TOP_H),
        Size = UDim2.new(1, -(SIDE_W + 1), 1, -TOP_H), BackgroundTransparency = 1, ClipsDescendants = true,
    }, main)

    -- ---------- window behaviour ----------
    local function clampOffset(ox, oy)
        local vp = viewport()
        ox = clamp(ox, -W / 2 - vp.X / 2 + 120, vp.X / 2 + W / 2 - 120)
        oy = clamp(oy, H / 2 - vp.Y / 2, vp.Y / 2 + H / 2 - 60)
        return ox, oy
    end

    local sx, sy
    makeDraggable(conns, dragHandle, function()
        sx, sy = main.Position.X.Offset, main.Position.Y.Offset
    end, function(d)
        local ox, oy = clampOffset(sx + d.X, sy + d.Y)
        main.Position = UDim2.new(0.5, ox, 0.5, oy)
    end)

    -- resize grip (bottom-right)
    local grip = create("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(30, 30), ZIndex = 20,
    }, main)
    for i = 0, 2 do
        for j = 0, 2 - i do
            local dot = create("Frame", {
                AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -(6 + i * 6), 1, -(6 + j * 6)),
                Size = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5,
                BorderSizePixel = 0, ZIndex = 21,
            }, grip)
            corner(dot, "full")
        end
    end
    local rW, rH
    makeDraggable(conns, grip, function() rW, rH = W, H end, function(d)
        local vp = viewport()
        W = clamp(rW + d.X, MIN_W, math.max(MIN_W, vp.X * 0.95))
        H = clamp(rH + d.Y, MIN_H, math.max(MIN_H, vp.Y * 0.92))
        main.Size = UDim2.fromOffset(W, H)
    end)

    -- keep the window on screen if the screen changes (rotation etc.)
    connect(conns, gui:GetPropertyChangedSignal("AbsoluteSize"), function()
        local vp = viewport()
        W = clamp(W, MIN_W, math.max(MIN_W, vp.X * 0.95))
        H = clamp(H, MIN_H, math.max(MIN_H, vp.Y * 0.92))
        main.Size = UDim2.fromOffset(W, H)
        local ox, oy = clampOffset(main.Position.X.Offset, main.Position.Y.Offset)
        main.Position = UDim2.new(0.5, ox, 0.5, oy)
    end)

    -- ---------- floating button (shown while minimised) ----------
    local float = create("TextButton", {
        Name = "Float", Text = opts.FloatText or string.sub(opts.Title or "V", 1, 1),
        Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = WHITE, AutoButtonColor = false,
        BackgroundColor3 = Color3.fromRGB(10, 10, 14), Size = UDim2.fromOffset(42, 42),
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Visible = false, ZIndex = 50,
    }, gui)
    corner(float, "full")
    stroke(float, Color3.new(0, 0, 0), 0, 1.5)

    function Window:SetVisible(v)
        main.Visible = v
        float.Visible = not v
    end

    local fStart, fMoved = nil, false
    makeDraggable(conns, float, function()
        fStart, fMoved = float.Position, false
    end, function(d)
        if d.Magnitude > 6 then fMoved = true end
        if fMoved then
            float.Position = UDim2.new(fStart.X.Scale, fStart.X.Offset + d.X, fStart.Y.Scale, fStart.Y.Offset + d.Y)
        end
    end, function()
        if not fMoved then Window:SetVisible(true) end
    end)

    -- traffic-light buttons
    function Window:Destroy()
        bgToken += 1
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        gui:Destroy()
    end
    connect(conns, redBtn.MouseButton1Click, function() Window:Destroy() end)
    connect(conns, yellowBtn.MouseButton1Click, function() Window:SetVisible(false) end)

    local maximised, rest = false, nil
    connect(conns, greenBtn.MouseButton1Click, function()
        local vp = viewport()
        if not maximised then
            rest = { W = W, H = H, pos = main.Position }
            W, H = vp.X * 0.95, vp.Y * 0.92
            maximised = true
            tween(main, 0.2, { Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, 0, 0.5, 0) })
        else
            W, H = rest.W, rest.H
            maximised = false
            tween(main, 0.2, { Size = UDim2.fromOffset(W, H), Position = rest.pos })
        end
    end)

    -- optional keyboard toggle (PC)
    if opts.ToggleKey then
        connect(conns, UserInputService.InputBegan, function(input, processed)
            if not processed and input.KeyCode == opts.ToggleKey then
                Window:SetVisible(not main.Visible)
            end
        end)
    end

    -- ---------- notifications ----------
    local toasts = create("Frame", {
        Name = "Toasts", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12),
        Size = UDim2.fromOffset(230, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    }, gui)
    create("UIListLayout", {
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
    }, toasts)

    function Window:Notify(n)
        n = n or {}
        local toast = create("Frame", {
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Color3.fromRGB(16, 16, 22), BackgroundTransparency = 1, BorderSizePixel = 0,
        }, toasts)
        corner(toast, 8)
        local st = stroke(toast, WHITE, 1, 1)
        create("UIPadding", {
            PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
            PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
        }, toast)
        create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, toast)
        local t1 = create("TextLabel", {
            Text = n.Title or "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
            BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 1,
        }, toast)
        local t2 = create("TextLabel", {
            Text = n.Content or "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB,
            BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
            TextTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        }, toast)
        tween(toast, 0.2, { BackgroundTransparency = 0.1 })
        tween(st, 0.2, { Transparency = 0.85 })
        tween(t1, 0.2, { TextTransparency = 0 })
        tween(t2, 0.2, { TextTransparency = 0 })
        task.delay(n.Duration or 3, function()
            if not toast.Parent then return end
            tween(toast, 0.25, { BackgroundTransparency = 1 })
            tween(st, 0.25, { Transparency = 1 })
            tween(t1, 0.25, { TextTransparency = 1 })
            tween(t2, 0.25, { TextTransparency = 1 })
            task.wait(0.3)
            if toast.Parent then toast:Destroy() end
        end)
    end

    -- ==========================================================
    -- Tabs & elements
    -- ==========================================================
    function Window:SelectTab(tab)
        for _, t in ipairs(Window.Tabs) do
            local on = (t == tab)
            t.Page.Visible = on
            tween(t.Button, 0.15, { BackgroundTransparency = on and 0.78 or 1 })
            tween(t.Label, 0.15, { TextColor3 = on and WHITE or SUB })
            tween(t.IconLabel, 0.15, { TextColor3 = on and WHITE or SUB })
        end
    end

    function Window:AddTab(tabOpts)
        tabOpts = tabOpts or {}
        local Tab = { Name = tabOpts.Name or "Tab", _order = 0 }

        local btn = create("TextButton", {
            Name = "Tab_" .. Tab.Name, Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = #Window.Tabs + 1,
        }, tabList)
        corner(btn, 8)

        local iconLbl = create("TextLabel", {
            Text = tabOpts.Icon or "●", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = SUB,
            BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(20, 30),
        }, btn)
        local lbl = create("TextLabel", {
            Text = Tab.Name, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = SUB,
            BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -34, 1, 0),
        }, btn)

        local page = create("ScrollingFrame", {
            Name = "Page_" .. Tab.Name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(200, 200, 215),
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
        }, content)
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
        create("UIPadding", {
            PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 30),
            PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 10),
        }, page)

        Tab.Button, Tab.Label, Tab.IconLabel, Tab.Page = btn, lbl, iconLbl, page
        Window.Tabs[#Window.Tabs + 1] = Tab
        connect(conns, btn.MouseButton1Click, function() Window:SelectTab(Tab) end)
        if #Window.Tabs == 1 then Window:SelectTab(Tab) end

        local function nextOrder()
            Tab._order += 1
            return Tab._order
        end

        local function makeCard(height)
            local card = create("Frame", {
                Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Color3.fromRGB(10, 10, 14),
                BackgroundTransparency = 0.35, BorderSizePixel = 0, LayoutOrder = nextOrder(),
            }, page)
            corner(card, 8)
            stroke(card, WHITE, 0.92, 1)
            return card
        end

        local function addTexts(card, name, desc, rightPad)
            create("TextLabel", {
                Text = name or "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
                BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(12, desc and 7 or 0), Size = UDim2.new(1, -(rightPad or 70), 0, desc and 16 or 38),
            }, card)
            if desc then
                create("TextLabel", {
                    Text = desc, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = SUB,
                    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
                    Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -(rightPad or 70), 0, 20),
                }, card)
            end
        end

        -- ---------- Section ----------
        function Tab:AddSection(name, desc)
            local row = create("Frame", {
                Size = UDim2.new(1, 0, 0, desc and 36 or 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(),
            }, page)
            local ring = create("Frame", {
                Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(4, 3), BackgroundTransparency = 1,
            }, row)
            corner(ring, "full")
            stroke(ring, WHITE, 0.15, 1.5)
            create("TextLabel", {
                Text = name or "", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE,
                BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
                Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 0, 20),
            }, row)
            if desc then
                create("TextLabel", {
                    Text = desc, Font = Enum.Font.Code, TextSize = 10, TextColor3 = SUB,
                    BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
                    Position = UDim2.fromOffset(26, 19), Size = UDim2.new(1, -26, 0, 14),
                }, row)
            end
        end

        -- ---------- Label ----------
        function Tab:AddLabel(text)
            local card = makeCard(34)
            local l = create("TextLabel", {
                Text = text or "", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB,
                BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
                Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0),
            }, card)
            return { Set = function(_, t) l.Text = t end }
        end

        -- ---------- Toggle ----------
        function Tab:AddToggle(cfg)
            cfg = cfg or {}
            local card = makeCard(cfg.Desc and 48 or 38)
            addTexts(card, cfg.Name, cfg.Desc, 70)

            local track = create("Frame", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                Size = UDim2.fromOffset(38, 20), BackgroundColor3 = Color3.fromRGB(70, 70, 82), BorderSizePixel = 0,
            }, card)
            corner(track, "full")
            local knob = create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
                Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromRGB(205, 205, 215), BorderSizePixel = 0,
            }, track)
            corner(knob, "full")
            local hit = create("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5,
            }, card)

            local state = false
            local obj = {}
            local function set(v, silent)
                state = v and true or false
                tween(track, 0.15, { BackgroundColor3 = state and accent or Color3.fromRGB(70, 70, 82) })
                tween(knob, 0.15, {
                    Position = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    BackgroundColor3 = state and Color3.fromRGB(28, 28, 36) or Color3.fromRGB(205, 205, 215),
                })
                if not silent and cfg.Callback then task.spawn(cfg.Callback, state) end
            end
            connect(conns, hit.MouseButton1Click, function() set(not state) end)
            function obj:Set(v) set(v, false) end
            function obj:Get() return state end
            if cfg.Default then set(true, false) end
            return obj
        end

        -- ---------- Slider ----------
        function Tab:AddSlider(cfg)
            cfg = cfg or {}
            local min, max, inc = cfg.Min or 0, cfg.Max or 100, cfg.Increment or 1
            local value = clamp(cfg.Default or min, min, max)
            local card = makeCard(cfg.Desc and 62 or 52)
            addTexts(card, cfg.Name, cfg.Desc, 70)

            local valueLbl = create("TextLabel", {
                Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundTransparency = 1,
                TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -62, 0, 7), Size = UDim2.fromOffset(50, 16),
            }, card)
            local track = create("Frame", {
                Position = UDim2.new(0, 12, 1, -14), Size = UDim2.new(1, -24, 0, 6),
                BackgroundColor3 = Color3.fromRGB(70, 70, 82), BorderSizePixel = 0,
            }, card)
            corner(track, "full")
            local fill = create("Frame", {
                Size = UDim2.fromScale(0, 1), BackgroundColor3 = accent, BorderSizePixel = 0,
            }, track)
            corner(fill, "full")
            local knob = create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
                Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0,
            }, fill)
            corner(knob, "full")
            -- generous touch area around the thin track
            local hit = create("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
                Position = UDim2.new(0, 6, 1, -30), Size = UDim2.new(1, -12, 0, 30), ZIndex = 5,
            }, card)

            local function render()
                local a = (max > min) and ((value - min) / (max - min)) or 0
                fill.Size = UDim2.fromScale(a, 1)
                valueLbl.Text = tostring(value) .. (cfg.Suffix or "")
            end
            render()

            local function setValue(v, silent)
                v = clamp(math.floor(v / inc + 0.5) * inc, min, max)
                if v == value then return end
                value = v
                render()
                if not silent and cfg.Callback then task.spawn(cfg.Callback, value) end
            end

            local function fromX(x)
                local w = math.max(track.AbsoluteSize.X, 1)
                local a = clamp((x - track.AbsolutePosition.X) / w, 0, 1)
                setValue(min + a * (max - min), false)
            end

            local dragging, dragInput = false, nil
            connect(conns, hit.InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, dragInput = true, input
                    page.ScrollingEnabled = false -- stop the page from scrolling while sliding
                    fromX(input.Position.X)
                    input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            dragging = false
                            page.ScrollingEnabled = true
                        end
                    end)
                end
            end)
            connect(conns, UserInputService.InputChanged, function(input)
                if dragging and (input == dragInput
                    or input.UserInputType == Enum.UserInputType.MouseMovement
                    or input.UserInputType == Enum.UserInputType.Touch) then
                    fromX(input.Position.X)
                end
            end)

            local obj = {}
            function obj:Set(v) setValue(v, false) end
            function obj:Get() return value end
            return obj
        end

        -- ---------- Button ----------
        function Tab:AddButton(cfg)
            cfg = cfg or {}
            local card = makeCard(cfg.Desc and 48 or 38)
            addTexts(card, cfg.Name, cfg.Desc, 50)
            create("TextLabel", {
                Text = "›", Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = WHITE,
                BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -12, 0.5, -1), Size = UDim2.fromOffset(20, 24),
            }, card)
            local hit = create("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5,
            }, card)
            connect(conns, hit.MouseButton1Click, function()
                tween(card, 0.08, { BackgroundTransparency = 0.15 })
                task.delay(0.12, function() tween(card, 0.15, { BackgroundTransparency = 0.35 }) end)
                if cfg.Callback then task.spawn(cfg.Callback) end
            end)
        end

        -- ---------- Dropdown ----------
        function Tab:AddDropdown(cfg)
            cfg = cfg or {}
            local options = cfg.Options or {}
            local ROW, HEAD = 28, 38
            local card = makeCard(HEAD)
            card.ClipsDescendants = true
            addTexts(card, cfg.Name, nil, 140)

            local current = cfg.Default or options[1]
            local valueLbl = create("TextLabel", {
                Text = tostring(current or "-") .. "  ▾", Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB,
                BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(130, HEAD),
            }, card)

            local list = create("Frame", {
                Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, #options * ROW), BackgroundTransparency = 1,
            }, card)
            create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)

            local open = false
            local function setOpen(v)
                open = v
                tween(card, 0.15, { Size = UDim2.new(1, 0, 0, v and (HEAD + #options * ROW) or HEAD) })
            end
            local function choose(opt, silent)
                current = opt
                valueLbl.Text = tostring(opt) .. "  ▾"
                if not silent and cfg.Callback then task.spawn(cfg.Callback, opt) end
            end

            for i, opt in ipairs(options) do
                local b = create("TextButton", {
                    Text = "   " .. tostring(opt), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = SUB,
                    TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, BackgroundColor3 = WHITE,
                    BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, ROW), LayoutOrder = i,
                }, list)
                connect(conns, b.MouseButton1Click, function()
                    choose(opt, false)
                    setOpen(false)
                end)
            end

            local head = create("TextButton", {
                Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD), ZIndex = 5,
            }, card)
            connect(conns, head.MouseButton1Click, function() setOpen(not open) end)

            local obj = {}
            function obj:Set(v) choose(v, false) end
            function obj:Get() return current end
            if cfg.Default and cfg.Callback then task.spawn(cfg.Callback, current) end
            return obj
        end

        return Tab
    end

    -- initial background
    if opts.Background then Window:SetBackground(opts.Background) end

    return Window
end

-- ==========================================================
-- EXAMPLE (delete everything below, or set RUN_DEMO = false, when you build your own menu)
-- ==========================================================
local RUN_DEMO = true

if RUN_DEMO then
    local Window = Library:CreateWindow({
        Title    = "FuckHub",
        Subtitle = "PetaPeta",
        Accent   = Color3.fromRGB(240, 240, 250),
        ToggleKey = Enum.KeyCode.RightShift, -- PC only; on phones use the yellow dot / floating button

        -- Pick ONE background. With no Url the window shows a purple gradient.
        Background = {
            Type = "Image",   -- "Image" | "Video" | "Sheet" | "Frames"
            Url  = "",        -- direct link, e.g. https://raw.githubusercontent.com/you/repo/main/bg.png
            Darkness = 0.42,  -- 0 = no dark overlay, 0.9 = very dark

            -- Type = "Video":  Url = ".../bg.webm"
            -- Type = "Sheet":  Url = ".../sheet.png", Columns = 5, Rows = 4, Frames = 20, Fps = 12,
            --                  SheetSize = Vector2.new(1024, 1024)   -- pixel size of the sheet image
            -- Type = "Frames": Urls = { ".../f1.png", ".../f2.png" }, Fps = 12
        },
    })

    local main = Window:AddTab({ Name = "Main", Icon = "⌂" })
    main:AddSection("Player", "Movement and player settings")
    main:AddToggle({
        Name = "Auto Sprint", Desc = "Run faster automatically",
        Callback = function(on) print("Auto Sprint:", on) end,
    })
    main:AddSlider({
        Name = "WalkSpeed", Desc = "Adjust movement speed", Min = 16, Max = 100, Default = 16,
        Callback = function(v)
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildWhichIsA("Humanoid")
            if hum then hum.WalkSpeed = v end
        end,
    })
    main:AddSlider({
        Name = "JumpPower", Desc = "Adjust jump height", Min = 50, Max = 200, Default = 50,
        Callback = function(v)
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildWhichIsA("Humanoid")
            if hum then
                hum.UseJumpPower = true
                hum.JumpPower = v
            end
        end,
    })

    local misc = Window:AddTab({ Name = "Misc", Icon = "▦" })
    misc:AddSection("Extras")
    misc:AddButton({
        Name = "Test notification", Desc = "Shows a toast in the corner",
        Callback = function() Window:Notify({ Title = "VelaUI", Content = "It works!", Duration = 3 }) end,
    })
    misc:AddDropdown({
        Name = "Language", Options = { "English", "Tiếng Việt" }, Default = "English",
        Callback = function(v) print("Language:", v) end,
    })
    misc:AddLabel("Tip: drag the title bar to move, drag the bottom-right corner to resize.")
end

return Library
