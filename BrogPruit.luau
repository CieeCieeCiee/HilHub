local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer

--==================================================
-- CHARACTER
--==================================================

local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local hrp = character:WaitForChild("HumanoidRootPart")

--==================================================
-- TARGET COORDINATES (MANUAL TP)
--==================================================

local TARGET_PRISON = Vector3.new(4872.84, 10.86, 716.06)
local TARGET_FROZEN = Vector3.new(1298.14, 23.89, -1362.61)
local TARGET_CAFE   = Vector3.new(-380.41, 73.36, 303.24)
local TARGET_PIRATE = Vector3.new(-1004.15, 7.00, 3856.12)

--==================================================
-- TARGET COORDINATES (TOGGLE LOCK)
--==================================================

local TARGET_P1 = Vector3.new(5351.27, 8.91, 1095.33)
local TARGET_P2 = Vector3.new(5522.91, 10.63, 930.93)
local TARGET_P3 = Vector3.new(5075.45, 12.05, 453.28)

--==================================================
-- SETTINGS & VARIABLES
--==================================================

local FLY_SPEED = 300
local ARRIVE_DISTANCE = 3
local SMOOTHNESS = 0.3

-- Pengaturan NPC Gacha
local TARGET_NPC_NAME = "Blox Fruit Gacha"
local INTERACT_DISTANCE = 15

local flying = false
local flyConnection = nil
local savedCollisions = {}

-- Variable untuk Toggle Lock
local p1Active = false
local p2Active = false
local p3Active = false
local lockConnection = nil

-- Variable untuk High Jump, Auto Interact & Gacha
local highJump = false
local autoInteractNPC = false
local hasInteracted = false
local gachaBusy = false

--==================================================
-- GUI
--==================================================

local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("SimpleUI")
if oldGui then
    oldGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SimpleUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

--==================================================
-- MAIN FRAME
--==================================================

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 350)
frame.Position = UDim2.new(0, 20, 0, 100)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.4
frame.BorderSizePixel = 0
frame.Parent = screenGui

Instance.new("UICorner", frame)

--==================================================
-- TITLE
--==================================================

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 35)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Simple UI"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = frame

--==================================================
-- COORDINATE LABEL
--==================================================

local coordLabel = Instance.new("TextLabel")
coordLabel.Size = UDim2.new(1, -20, 0, 55)
coordLabel.Position = UDim2.new(0, 10, 0, 35)
coordLabel.BackgroundTransparency = 1
coordLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
coordLabel.Font = Enum.Font.Gotham
coordLabel.TextSize = 12
coordLabel.TextWrapped = true
coordLabel.Text = "X: 0\nY: 0\nZ: 0"
coordLabel.Parent = frame

--==================================================
-- STATUS
--==================================================

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 25)
statusLabel.Position = UDim2.new(0, 10, 0, 90)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 12
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Parent = frame

--==================================================
-- FUNCTION CREATE BUTTON
--==================================================

local function createButton(name, text, position, size)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = size or UDim2.new(0, 110, 0, 30)
    button.Position = position
    button.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    button.BackgroundTransparency = 0.3
    button.BorderSizePixel = 0
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 12
    button.Text = text
    button.Parent = frame

    Instance.new("UICorner", button)
    return button
end

--==================================================
-- BUTTONS SETUP
--==================================================

-- Row 1: Fly TP
local tpPrisonButton = createButton("GoToPrison", "Prison", UDim2.new(0, 10, 0, 120))
local tpFrozenButton = createButton("GoToFrozen", "Frozen", UDim2.new(0, 140, 0, 120))

-- Row 2: Fly TP
local tpCafeButton = createButton("GoToCafe", "Cafe", UDim2.new(0, 10, 0, 155))
local tpPirateButton = createButton("GoToPirate", "Pirate", UDim2.new(0, 140, 0, 155))

-- Row 3: Lock Position Toggles
local btnP1 = createButton("ToggleP1", "P1: OFF", UDim2.new(0, 10, 0, 190))
local btnP2 = createButton("ToggleP2", "P2: OFF", UDim2.new(0, 140, 0, 190))

-- Row 4: P3 & HighJump
local btnP3 = createButton("ToggleP3", "P3: OFF", UDim2.new(0, 10, 0, 225))
local jumpButton = createButton("HighJump", "High Jump: OFF", UDim2.new(0, 140, 0, 225))

-- Row 5: Gacha Fruit Auto Buy (Jarak Jauh)
local gachaButton = createButton(
    "GachaFruit",
    "Gacha Fruit (Auto Buy)",
    UDim2.new(0, 10, 0, 265),
    UDim2.new(0, 240, 0, 35)
)
gachaButton.BackgroundColor3 = Color3.fromRGB(180, 130, 30)

-- Row 6: Auto Interact saat Dekat NPC
local autoInteractButton = createButton(
    "AutoInteract",
    "Auto Talk NPC: OFF",
    UDim2.new(0, 10, 0, 308),
    UDim2.new(0, 240, 0, 30)
)

--==================================================
-- COLLISION SYSTEM
--==================================================

local function setCollision(enabled)
    if not character then return end

    if not enabled then
        table.clear(savedCollisions)
        for _, obj in ipairs(character:GetDescendants()) do
            if obj:IsA("BasePart") then
                savedCollisions[obj] = obj.CanCollide
                obj.CanCollide = false
            end
        end
    else
        for obj, wasCollidable in pairs(savedCollisions) do
            if obj and obj.Parent then
                obj.CanCollide = wasCollidable
            end
        end
        table.clear(savedCollisions)
    end
end

--==================================================
-- STOP ALL MOVEMENT & LOCKS
--==================================================

local function stopFlying()
    flying = false
    if flyConnection then
        flyConnection:Disconnect()
        flyConnection = nil
    end
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
    if humanoid then
        humanoid.AutoRotate = true
    end
    setCollision(true)
    statusLabel.Text = "Status: Ready"
    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
end

local function stopLocking()
    p1Active = false
    p2Active = false
    p3Active = false

    btnP1.Text = "P1: OFF"
    btnP1.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btnP2.Text = "P2: OFF"
    btnP2.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btnP3.Text = "P3: OFF"
    btnP3.BackgroundColor3 = Color3.fromRGB(50, 50, 50)

    if lockConnection then
        lockConnection:Disconnect()
        lockConnection = nil
    end

    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end

    statusLabel.Text = "Status: Ready"
    statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
end

--==================================================
-- TOGGLE LOCK POSITION FUNCTION
--==================================================

local function toggleLockPosition(targetPos, targetName, activeStateSetter, currentActive)
    stopFlying()

    if currentActive then
        stopLocking()
    else
        stopLocking()
        activeStateSetter(true)

        statusLabel.Text = "Status: Locked to " .. targetName
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)

        lockConnection = RunService.Stepped:Connect(function()
            if hrp and hrp.Parent then
                hrp.CFrame = CFrame.new(targetPos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
        end)
    end
end

--==================================================
-- FLY TO POSITION
--==================================================

local function flyToPosition(targetPosition, onArrived)
    stopLocking()
    stopFlying()
    task.wait()

    if not character or not hrp or not humanoid then return end

    flying = true
    humanoid.AutoRotate = false
    setCollision(false)

    statusLabel.Text = "Status: Flying..."
    statusLabel.TextColor3 = Color3.fromRGB(255, 220, 80)

    flyConnection = RunService.Heartbeat:Connect(function(deltaTime)
        if not flying then return end
        if not character.Parent or not hrp.Parent then
            stopFlying()
            return
        end

        local currentPosition = hrp.Position
        local offset = targetPosition - currentPosition
        local distance = offset.Magnitude

        if distance <= ARRIVE_DISTANCE then
            hrp.CFrame = CFrame.new(targetPosition)
            stopFlying()
            statusLabel.Text = "Status: Arrived"
            statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)

            if onArrived then
                task.spawn(function()
                    task.wait(0.2)
                    onArrived()
                end)
            end
            return
        end

        local direction = offset.Unit
        local moveDistance = FLY_SPEED * deltaTime
        if moveDistance > distance then moveDistance = distance end

        local newPosition = currentPosition + direction * moveDistance
        local targetCFrame = CFrame.lookAt(newPosition, newPosition + direction)
        local smoothCFrame = hrp.CFrame:Lerp(targetCFrame, math.clamp(SMOOTHNESS, 0, 1))

        hrp.CFrame = smoothCFrame
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)
end

--==================================================
-- NPC INTERACT & AUTO-CLICK GACHA UI
--==================================================

local function findTargetNPC()
    local npcsFolder = workspace:FindFirstChild("NPCs")
    if npcsFolder then
        local npc = npcsFolder:FindFirstChild(TARGET_NPC_NAME)
        if npc then return npc end
    end
    return workspace:FindFirstChild(TARGET_NPC_NAME, true)
end

local function clickGuiButton(button)
    if not button or not button:IsA("GuiButton") then return false end

    -- Cara 1: Panggil event tombol langsung
    if firesignal then
        pcall(firesignal, button.MouseButton1Click)
        pcall(firesignal, button.Activated)
        return true
    elseif getconnections then
        for _, conn in ipairs(getconnections(button.MouseButton1Click)) do
            pcall(function() conn:Fire() end)
        end
        for _, conn in ipairs(getconnections(button.Activated)) do
            pcall(function() conn:Fire() end)
        end
        return true
    end

    -- Cara 2: Fallback klik koordinat layar di tengah tombol
    local inset = GuiService:GetGuiInset()
    local pos = button.AbsolutePosition
    local size = button.AbsoluteSize
    local clickX = pos.X + (size.X / 2)
    local clickY = pos.Y + (size.Y / 2) + inset.Y

    VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, true, game, 1)
    task.wait(0.05)
    VirtualInputManager:SendMouseButtonEvent(clickX, clickY, 0, false, game, 1)
    return true
end

local function talkToNPC(npc)
    if not npc then return false end

    -- Opsi 1: ProximityPrompt
    local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        if fireproximityprompt then
            pcall(fireproximityprompt, prompt)
        else
            local key = prompt.KeyboardKeyCode ~= Enum.KeyCode.Unknown and prompt.KeyboardKeyCode or Enum.KeyCode.E
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            task.wait((prompt.HoldDuration or 0) + 0.1)
            VirtualInputManager:SendKeyEvent(false, key, false, game)
        end
        return true
    end

    -- Opsi 2: ClickDetector
    local clickDetector = npc:FindFirstChildWhichIsA("ClickDetector", true)
    if clickDetector and fireclickdetector then
        pcall(fireclickdetector, clickDetector)
        return true
    end

    -- Opsi 3: Fallback klik pada posisi layar NPC
    local camera = workspace.CurrentCamera
    if camera then
        local okPivot, pivot = pcall(function() return npc:GetPivot() end)
        if okPivot and pivot then
            local screenPoint, onScreen = camera:WorldToViewportPoint(pivot.Position)
            if onScreen then
                VirtualInputManager:SendMouseButtonEvent(screenPoint.X, screenPoint.Y, 0, true, game, 1)
                task.wait(0.05)
                VirtualInputManager:SendMouseButtonEvent(screenPoint.X, screenPoint.Y, 0, false, game, 1)
                return true
            end
        end
    end

    return false
end

local function autoClickGachaUI(timeout)
    local startTime = tick()
    local clickedRandom = false

    while tick() - startTime < (timeout or 4) do
        for _, obj in ipairs(playerGui:GetDescendants()) do
            if obj:IsA("GuiButton") and obj.Visible then
                local labelText = ""
                if obj:IsA("TextButton") then
                    labelText = obj.Text or ""
                else
                    local innerLabel = obj:FindFirstChildWhichIsA("TextLabel", true)
                    if innerLabel then
                        labelText = innerLabel.Text or ""
                    end
                end

                -- Langkah 1: Klik opsi "Random Fruit" pada dialog Zioles
                if not clickedRandom and string.find(labelText, "Random Fruit") then
                    clickGuiButton(obj)
                    clickedRandom = true
                    task.wait(0.3)
                end

                -- Langkah 2: Klik tombol harga Beli (format "$176,200" dll)
                if string.match(labelText, "^%$[%d,]+$") then
                    clickGuiButton(obj)
                    return true, labelText
                end
            end
        end
        task.wait(0.1)
    end

    return false, nil
end

--==================================================
-- GACHA FRUIT AUTO BUY (REMOTE JARAK JAUH + UI FALLBACK)
--==================================================

-- Opsional: tutup otomatis animasi spin "Zioles' Gacha Box" saat muncul
local autoCloseSpinner = false
playerGui.ChildAdded:Connect(function(child)
    if autoCloseSpinner and child.Name == "SpinnerWindow" then
        task.wait(0.1)
        child:Destroy()
    end
end)

-- Fungsi opsional untuk langsung simpan buah hasil Gacha ke Inventory
local function storeRolledFruit(commF)
    task.wait(0.5)
    for _, container in ipairs({player.Backpack, character}) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and string.find(tool.Name, "Fruit") then
                    local ori = tool:GetAttribute("OriginalName") or tool.Name
                    pcall(function()
                        commF:InvokeServer("StoreFruit", ori, tool)
                    end)
                end
            end
        end
    end
end

-- Fungsi Gacha Fruit Jarak Jauh (berdasarkan pola DLCBoxData)
local function buyGachaFruit()
    if gachaBusy then return end
    gachaBusy = true

    gachaButton.Text = "Memproses Gacha..."
    gachaButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
    statusLabel.Text = "Status: Memanggil Gacha..."
    statusLabel.TextColor3 = Color3.fromRGB(255, 220, 80)

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")

    if not commF then
        statusLabel.Text = "Status: CommF_ tidak ditemukan"
        statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    else
        local ok, res = pcall(function()
            return commF:InvokeServer("Cousin", "DLCBoxData")
        end)

        -- Cadangan jika server masih pakai argumen "Buy"
        if not ok or res == nil or res == false then
            local ok2, res2 = pcall(function()
                return commF:InvokeServer("Cousin", "Buy")
            end)
            if ok2 and res2 ~= nil then
                ok, res = ok2, res2
            end
        end

        if ok then
            if type(res) == "string" and res ~= "" then
                statusLabel.Text = "Status: " .. res
                statusLabel.TextColor3 = Color3.fromRGB(255, 180, 80)
            else
                statusLabel.Text = "Status: Gacha dikirim! Cek tas/spin"
                statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
                -- Aktifkan baris di bawah kalau mau buah otomatis disimpan ke inventory:
                -- storeRolledFruit(commF)
            end
        else
            statusLabel.Text = "Status: Error invoke Gacha"
            statusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        end
    end

    task.wait(1)
    gachaButton.Text = "Gacha Fruit (Auto Buy)"
    gachaButton.BackgroundColor3 = Color3.fromRGB(180, 130, 30)
    gachaBusy = false
end

--==================================================
-- BUTTON EVENTS - FLY TP
--==================================================

tpPrisonButton.MouseButton1Click:Connect(function()
    task.spawn(function() flyToPosition(TARGET_PRISON) end)
end)

tpFrozenButton.MouseButton1Click:Connect(function()
    task.spawn(function() flyToPosition(TARGET_FROZEN) end)
end)

tpCafeButton.MouseButton1Click:Connect(function()
    task.spawn(function()
        flyToPosition(TARGET_CAFE, function()
            if autoInteractNPC then
                local npc = findTargetNPC()
                if npc then
                    hasInteracted = true
                    talkToNPC(npc)
                end
            end
        end)
    end)
end)

tpPirateButton.MouseButton1Click:Connect(function()
    task.spawn(function() flyToPosition(TARGET_PIRATE) end)
end)

--==================================================
-- BUTTON EVENTS - TOGGLE LOCKS
--==================================================

btnP1.MouseButton1Click:Connect(function()
    local nextState = not p1Active
    toggleLockPosition(TARGET_P1, "P1", function(val) p1Active = val end, p1Active)
    if nextState then
        btnP1.Text = "P1: ON"
        btnP1.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
    end
end)

btnP2.MouseButton1Click:Connect(function()
    local nextState = not p2Active
    toggleLockPosition(TARGET_P2, "P2", function(val) p2Active = val end, p2Active)
    if nextState then
        btnP2.Text = "P2: ON"
        btnP2.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
    end
end)

btnP3.MouseButton1Click:Connect(function()
    local nextState = not p3Active
    toggleLockPosition(TARGET_P3, "P3", function(val) p3Active = val end, p3Active)
    if nextState then
        btnP3.Text = "P3: ON"
        btnP3.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
    end
end)

--==================================================
-- BUTTON EVENTS - HIGH JUMP, GACHA & AUTO TALK
--==================================================

jumpButton.MouseButton1Click:Connect(function()
    highJump = not highJump

    if highJump then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = 100
        jumpButton.Text = "High Jump: ON"
        jumpButton.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
    else
        humanoid.UseJumpPower = true
        humanoid.JumpPower = 50
        jumpButton.Text = "High Jump: OFF"
        jumpButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    end
end)

gachaButton.MouseButton1Click:Connect(function()
    task.spawn(buyGachaFruit)
end)

autoInteractButton.MouseButton1Click:Connect(function()
    autoInteractNPC = not autoInteractNPC
    hasInteracted = false

    if autoInteractNPC then
        autoInteractButton.Text = "Auto Talk NPC: ON"
        autoInteractButton.BackgroundColor3 = Color3.fromRGB(60, 120, 60)
    else
        autoInteractButton.Text = "Auto Talk NPC: OFF"
        autoInteractButton.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    end
end)

--==================================================
-- UPDATE COORDINATE & AUTO INTERACT NPC
--==================================================

task.spawn(function()
    while screenGui.Parent do
        task.wait(0.1)
        if hrp and hrp.Parent then
            local position = hrp.Position
            coordLabel.Text = string.format("X: %.2f\nY: %.2f\nZ: %.2f", position.X, position.Y, position.Z)

            if autoInteractNPC and not flying and not gachaBusy then
                local npc = findTargetNPC()
                if npc then
                    local okPivot, pivot = pcall(function() return npc:GetPivot() end)
                    if okPivot and pivot then
                        local dist = (position - pivot.Position).Magnitude
                        if dist <= INTERACT_DISTANCE and not hasInteracted then
                            hasInteracted = true
                            statusLabel.Text = "Status: Talking to " .. TARGET_NPC_NAME
                            statusLabel.TextColor3 = Color3.fromRGB(100, 200, 255)
                            talkToNPC(npc)
                        elseif dist > INTERACT_DISTANCE + 5 then
                            hasInteracted = false
                        end
                    end
                end
            end
        end
    end
end)

--==================================================
-- CHARACTER RESPAWN
--==================================================

player.CharacterAdded:Connect(function(newCharacter)
    stopFlying()
    stopLocking()
    table.clear(savedCollisions)
    hasInteracted = false

    character = newCharacter
    humanoid = character:WaitForChild("Humanoid")
    hrp = character:WaitForChild("HumanoidRootPart")

    if highJump then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = 100
    else
        humanoid.UseJumpPower = true
        humanoid.JumpPower = 50
    end
end)

--==================================================
-- INITIAL SETUP
--==================================================

humanoid.UseJumpPower = true
humanoid.JumpPower = 50

statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(100, 255, 100)
