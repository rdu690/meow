local repo = 'https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/'
local Library = loadstring(game:HttpGet(repo .. 'Library.lua'))()

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")

-- =========================
-- STATE & CONFIG
-- =========================
local VoidState = {
    Enabled = false,
    Speed = 0,
    LastUpdate = 0,
    HeartbeatCon = nil,
    hrp = nil,
    clientc = nil
}

local OrbitState = {
    Enabled = false,
    Target = nil,
    Angle = 0,
    Distance = 5,
    Speed = 10,
    Mode = "Horizontal"
}

local SafeZoneState = {
    Enabled = false,
}

local Connections = {}

-- =========================
-- UTILS (ANTI-DETECTION)
-- =========================
local function betterRandom(mi, ma, dmi, dma)
    local val = math.random(mi, ma)
    repeat
        val = math.random(mi, ma)
    until val < dmi or val > dma
    return val
end

local function GetPlayerList()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then table.insert(list, p.Name) end
    end
    return list
end

-- =========================
-- VOID SYSTEM (RIVALS COMPATIBLE)
-- =========================
local function ToggleVoid(state)
    VoidState.Enabled = state
    
    if VoidState.HeartbeatCon then 
        VoidState.HeartbeatCon:Disconnect() 
        VoidState.HeartbeatCon = nil 
    end
    pcall(function() RunService:UnbindFromRenderStep("VoidBypass") end)

    if state then
        VoidState.HeartbeatCon = RunService.Heartbeat:Connect(function()
            if not VoidState.Enabled then return end
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                VoidState.hrp = hrp
                local currentTime = tick()
                if currentTime - VoidState.LastUpdate >= (VoidState.Speed / 100) then
                    VoidState.LastUpdate = currentTime
                    VoidState.clientc = hrp.CFrame
                    -- Bypass: Folosim valori mari dar nu infinite pentru a nu declanșa instabilități de motor fizic
                    hrp.CFrame = CFrame.new(betterRandom(-1e6, 1e6, -5e5, 5e5), betterRandom(-1e6, 1e6, -5e5, 5e5), betterRandom(-1e6, 1e6, -5e5, 5e5))
                end
            end
        end)

        RunService:BindToRenderStep("VoidBypass", Enum.RenderPriority.Camera.Value, function()
            if VoidState.hrp and VoidState.Enabled and VoidState.clientc then
                VoidState.hrp.CFrame = VoidState.clientc
                VoidState.hrp.AssemblyLinearVelocity = Vector3.zero
                VoidState.hrp.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    else
        if VoidState.hrp and VoidState.clientc then
            VoidState.hrp.CFrame = VoidState.clientc
            VoidState.hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end
end

-- =========================
-- MAIN LOGIC
-- =========================
local MainLoop = RunService.PostSimulation:Connect(function(dt)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    if SafeZoneState.Enabled then
        -- SafeZone discret (Sus, dar nu la infinitatea care dă kick)
        hrp.CFrame = hrp.CFrame + Vector3.new(0, 10000, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
    elseif OrbitState.Enabled and OrbitState.Target and not VoidState.Enabled then
        local targetPlayer = Players:FindFirstChild(OrbitState.Target)
        if targetPlayer and targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
            OrbitState.Angle = OrbitState.Angle + (OrbitState.Speed * dt)
            local targetHrp = targetPlayer.Character.HumanoidRootPart
            local offset = Vector3.zero
            
            if OrbitState.Mode == "Horizontal" then offset = Vector3.new(math.cos(OrbitState.Angle) * OrbitState.Distance, 0, math.sin(OrbitState.Angle) * OrbitState.Distance)
            elseif OrbitState.Mode == "Vertical" then offset = Vector3.new(0, math.cos(OrbitState.Angle) * OrbitState.Distance, math.sin(OrbitState.Angle) * OrbitState.Distance)
            elseif OrbitState.Mode == "Top Only" then offset = Vector3.new(math.cos(OrbitState.Angle) * (OrbitState.Distance/2), OrbitState.Distance, math.sin(OrbitState.Angle) * (OrbitState.Distance/2))
            elseif OrbitState.Mode == "Bottom Only" then offset = Vector3.new(math.cos(OrbitState.Angle) * (OrbitState.Distance/2), -OrbitState.Distance, math.sin(OrbitState.Angle) * (OrbitState.Distance/2)) end
            
            hrp.CFrame = CFrame.new(targetHrp.Position + offset, targetHrp.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end
end)
table.insert(Connections, MainLoop)

-- =========================
-- UI SETUP
-- =========================
local Window = Library:CreateWindow({ Title = 'meow.lua | discord.gg/topcheats', Center = true, AutoShow = true, MenuFadeTime = 0.2 })
local Tabs = { Main = Window:AddTab('Main'), Settings = Window:AddTab('Settings') }

local VoidGroup = Tabs.Main:AddLeftGroupbox('Void Control')
local SafeZoneGroup = Tabs.Main:AddLeftGroupbox('infinite safe zone')
local OrbitGroup = Tabs.Main:AddRightGroupbox('Advanced Orbit')

-- UI ELEMENTS
VoidGroup:AddToggle('Void_Toggle', { Text = 'Enable Void (Desync)', Default = false, Callback = function(v) ToggleVoid(v) end })
VoidGroup:AddSlider('Void_Speed', { Text = 'Void Delay', Default = 0, Min = 0, Max = 10, Rounding = 1, Callback = function(v) VoidState.Speed = v end })
VoidGroup:AddLabel('Void Keybind'):AddKeyPicker('VoidKey', { Default = 'V', SyncToggleState = true, Mode = 'Toggle', Text = 'Void', Callback = function(v) Toggles.Void_Toggle:SetValue(v) end })
VoidGroup:AddDivider()
VoidGroup:AddLabel('Tip: recommend using it as low as possible.', true)

SafeZoneGroup:AddToggle('SafeZone_Toggle', { Text = 'Active Safe Zone', Default = false, Callback = function(v) SafeZoneState.Enabled = v end })

OrbitGroup:AddDropdown('PlayerList', { Text = 'Select Target', Values = GetPlayerList(), Default = 1, Callback = function(v) OrbitState.Target = v end })
OrbitGroup:AddDropdown('OrbitMode', { Text = 'Orbit Mode', Values = {"Horizontal", "Vertical", "Top Only", "Bottom Only"}, Default = "Horizontal", Callback = function(v) OrbitState.Mode = v end })
OrbitGroup:AddToggle('Orbit_Active', { Text = 'Active Orbit', Default = false, Callback = function(v) OrbitState.Enabled = v end })
OrbitGroup:AddSlider('Orbit_Dist', { Text = 'Distance', Default = 5, Min = 2, Max = 30, Rounding = 1, Callback = function(v) OrbitState.Distance = v end })
OrbitGroup:AddSlider('Orbit_Spd', { Text = 'Speed', Default = 10, Min = 1, Max = 80, Rounding = 1, Callback = function(v) OrbitState.Speed = v end })
OrbitGroup:AddButton('Refresh Players', function() Options.PlayerList:SetValues(GetPlayerList()) end)
OrbitGroup:AddLabel('Tip:  risky')

-- SETTINGS & CLEAN UNLOAD
local MenuConfig = Tabs.Settings:AddLeftGroupbox('Menu Config')
local DangerZone = Tabs.Settings:AddLeftGroupbox('Danger Zone')

MenuConfig:AddLabel('Menu Bind'):AddKeyPicker('MenuBind', { Default = 'RightShift', NoUserView = true, Callback = function() Library:Toggle() end })

DangerZone:AddButton('Uninject Script', function()
    -- 1. Oprire instanțieri fizice
    SafeZoneState.Enabled = false
    OrbitState.Enabled = false
    ToggleVoid(false)
    
    -- 2. Curățare conexiuni
    for _, con in pairs(Connections) do
        pcall(function() con:Disconnect() end)
    end
    
    -- 3. Resetare Velocity pentru a evita flag de viteza la inchidere
    pcall(function()
        if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
        end
    end)

    -- 4. Unload total
    Library:Unload()
end)

table.insert(Connections, Players.PlayerAdded:Connect(function() Options.PlayerList:SetValues(GetPlayerList()) end))
table.insert(Connections, Players.PlayerRemoving:Connect(function() Options.PlayerList:SetValues(GetPlayerList()) end))

Library:SetWatermark('meow.lua | Rivals Undetected')