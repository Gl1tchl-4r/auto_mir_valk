-- getgenv().Configs = {
--     ["Mode"] = "mir", -- valk, mir (valk คือหาหมวก | mir คือหากระจก)
--     ["Main"] = { -- ไอดีหลักหาของเสกบอส
--         "XxStarBladeCodexX"
--     },
-- }

repeat wait() until game:IsLoaded() and game.Players.LocalPlayer and game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Main (minimal)")

task.spawn(function ()
    local args = {
        "SetTeam",
        "Marines"
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer(unpack(args))
        
    -- repeat wait() until game:IsLoaded() and game.Players.LocalPlayer.Character
        
    -- if game.PlaceId ~= 7449423635 then
    --     game:GetService("ReplicatedStorage").Remotes.CommF_:InvokeServer("TravelZou")
    -- else
    --     return
    -- end
end)

spawn(function ()
    for i,v in pairs(getconnections(game.Players.LocalPlayer.Idled)) do
        v:Disable()
    end
end)

local player = game.Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local hrp = character:WaitForChild("HumanoidRootPart")
local humanoid = character:WaitForChild("Humanoid")
local RunService = game:GetService("RunService")
local isTweening = false

local ReplicatedStorage = game:GetService("ReplicatedStorage")

getgenv().Flags = {
    ["Main"] = false, -- ตัวหลัก
    ["Farm"] = false -- ตัวรอตีบอส
}

if table.find(getgenv().Configs["Main"], player.Name) then
    getgenv().Flags["Main"] = true
else
    getgenv().Flags["Farm"] = true
end


player.CharacterAdded:Connect(function(newCharacter)
    character = newCharacter
    hrp = character:WaitForChild("HumanoidRootPart")
    humanoid = character:WaitForChild("Humanoid")
    isTweening = false
    workspace:FindFirstChild("TweenPart"):Destroy()
end)

RunService.Heartbeat:Connect(function ()
    pcall(function ()
        if isTweening and character and workspace:FindFirstChild("TweenPart") then
            hrp.CFrame = workspace.TweenPart.CFrame
        end
    end)
end)

local function creatTweenPart()
    local part = Instance.new("Part")
    part.Size = Vector3.new(1, 1, 1)
    part.Anchored = true
    part.CanCollide = false
    part.CFrame = game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame
    part.Transparency = 1
    part.Name = "TweenPart"
    part.Parent = workspace
    return part
end

local function tween(targetCFrame, _cancel)
    local TweenPart = workspace:FindFirstChild("TweenPart") or creatTweenPart()
    TweenPart.CFrame = game.Players.LocalPlayer.Character.HumanoidRootPart.CFrame

    if getgenv().startTween then
        getgenv().startTween:Cancel()
    end

    local distance = (targetCFrame.Position - TweenPart.Position).Magnitude
    
    if distance < 2 then
        TweenPart.CFrame = targetCFrame
        isTweening = true
        return
    end

    local TweenService = game:GetService("TweenService")

    local tweenInfo = TweenInfo.new(distance / 350, Enum.EasingStyle.Linear)
    
    isTweening = true

    getgenv().startTween = TweenService:Create(TweenPart, tweenInfo, {CFrame = targetCFrame})
    getgenv().startTween:Play()
    getgenv().startTween.Completed:Wait()

    if _cancel then isTweening = false end

end

local function tween_mob(targetPosition, mob)
    local hrp = mob:FindFirstChild("HumanoidRootPart")
    local humanoid = mob:FindFirstChild("Humanoid")
    if not humanoid or not hrp then return end
    
    for _, part in pairs(mob:GetDescendants()) do
        if part:IsA("BasePart") then -- ห้ามปิด RootPart ถ้าไม่จำเป็น
            part.CanCollide = false
        end
    end

    hrp.Anchored = false
    humanoid.WalkSpeed = 350 -- เร่งความเร็ว (ปรับตามใจชอบ)
    
    humanoid:MoveTo(targetPosition.Position)
    -- humanoid.MoveToFinished:Wait() -- รอจนถึง
    -- hrp.Anchored = true

end

local Net = require(ReplicatedStorage.Modules.Net)
local RegisterAttack = Net:RemoteEvent("RegisterAttack", true)
local RegisterHit = Net:RemoteEvent("RegisterHit", true)
local sessionId = tostring(player.UserId):sub(2,4) .. tostring(coroutine.running()):sub(11,15)

task.spawn(function()
    RegisterHit:FireServer(sessionId)
end)

local function getEnemies(range)
    local targets = {}
    local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return targets end
    
    for _, folder in {workspace.Enemies, workspace.Characters} do
        for _, enemy in pairs(folder:GetChildren()) do
            if enemy == player.Character then continue end
            local root = enemy:FindFirstChild("HumanoidRootPart")
            local hum = enemy:FindFirstChild("Humanoid")
            if root and hum and hum.Health > 0 and (root.Position - hrp.Position).Magnitude <= range then
                table.insert(targets, enemy)
            end
        end
    end
    return targets
end

local function attack()
    local char = player.Character
    if not char or not char:FindFirstChildOfClass("Tool") then return end
    
    local enemies = getEnemies(55)
    if #enemies == 0 then return end
    
    local hitList = {}
    local mainPart = nil
    
    local priorityParts = {"Head", "UpperTorso", "HumanoidRootPart", "RightHand", "LeftHand"}
    
    for _, enemy in ipairs(enemies) do
        local chosen = nil
        for _, name in ipairs(priorityParts) do
            chosen = enemy:FindFirstChild(name)
            if chosen then break end
        end
        if not chosen then chosen = enemy:FindFirstChild("HumanoidRootPart") end
        
        if chosen then
            table.insert(hitList, {enemy, chosen})
            if not mainPart then mainPart = chosen end
        end
    end
    
    if not mainPart then return end

    if not char:FindFirstChild("HasBuso") then
        ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso")
    end

    RegisterAttack:FireServer(-math.huge)
    RegisterHit:FireServer(mainPart, hitList, nil, sessionId)
    
    task.delay(0.025, function()
        RegisterHit:FireServer(true, nil, nil, sessionId)
    end)
end

local attCD = 0.1

spawn(function()
    while true do
        if player.Character then
            attack()
        end
        task.wait(attCD or 0.01)
    end
end)

local function checkItem(itemList_)
    local InventoryController = require(ReplicatedStorage.Controllers.UI.Inventory)
    local ItemReplication = require(ReplicatedStorage.Util.ItemReplication)
    
    local sum = {}
    local count_ = 0

    for _, item in ipairs(InventoryController:GetTiles()) do
        local itemId = item.ItemId
        local uid = item.NetworkedUID
        local count = ItemReplication.Quantity.readClient(itemId, uid) or 0

        for _, target in ipairs(itemList_) do
            if itemId == target.id then
                count_ = count
                table.insert(sum, target.name)
            end
        end
    end

    return count_, #sum

end

local function equipTool(typeTool)
    pcall(function()
        local backpack = game:GetService("Players").LocalPlayer.Backpack:GetChildren()
        for _, v in pairs(backpack) do
            if v:IsA("Tool") and (v.ToolTip == typeTool or v.Name == typeTool) then
                humanoid:EquipTool(v)
            end
        end
    end)
end

local function getEliteQuest()
    ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("EliteHunter")
end

local function isEliteSpawn()
    local Elite = tostring(game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("EliteHunter"))

    if string.find(Elite, "We heard some news") then
        return true
    end
    return false
end

local function getConnectBoss(_name)

    for _, eliteModel in pairs(_name) do
        if ReplicatedStorage:FindFirstChild(eliteModel) then
            return ReplicatedStorage:FindFirstChild(eliteModel)
        elseif workspace.Enemies:FindFirstChild(eliteModel) then
            return workspace.Enemies:FindFirstChild(eliteModel)
        end
    end
    return
end

local function getConnectEnemy(_name)
    if not hrp then return nil end

    local enemySpawns = workspace._WorldOrigin.EnemySpawns:GetChildren()
    local enemySpawned = workspace.Enemies:GetChildren()
    local enemiesList = _name
    local closestTarget = nil
    local closestDistance = math.huge

    for _, enemy in pairs(enemySpawned) do
        for _, enemyName in pairs(enemiesList) do
            if string.find(enemy.Name, enemyName) and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
                local targetHrp = enemy:FindFirstChild("HumanoidRootPart")
                if targetHrp then
                    local dist = (targetHrp.Position - hrp.Position).Magnitude
                    if dist < closestDistance then
                        closestDistance = dist
                        closestTarget = enemy
                    end
                end
            end
        end
    end

    if not closestTarget then
        for _, spawnPoint in pairs(enemySpawns) do
            for _, enemyName in pairs(enemiesList) do
                if string.find(spawnPoint.Name, enemyName) then
                    local dist = (spawnPoint.CFrame.Position - hrp.Position).Magnitude
                    if dist < closestDistance then
                        closestDistance = dist
                        closestTarget = spawnPoint
                    end
                end
            end
        end
    end

    if closestTarget then
        closestTarget:SetAttribute("inUse", true)
        if closestTarget:FindFirstChild("HumanoidRootPart") then
            closestTarget.HumanoidRootPart.CanCollide = false
        end
        return closestTarget
    end

    return nil
end

local function bringMob(enemyObject)
    local connectingEnemy = enemyObject
    local enemySpawned = workspace.Enemies:GetChildren()
    local allowned = {}

    for _, v in pairs(enemySpawned) do
        if not v:GetAttribute("inUse") and v.Name == connectingEnemy.Name then
            table.insert(allowned, v)
        end
    end

    for _, _v in pairs(allowned) do
        tween_mob(connectingEnemy:FindFirstChild("HumanoidRootPart"), _v)
    end

    return
end

local function getElite()
    local eliteList = {"Diablo", "Deandre", "Urban", "Tyrant of the Skies"}
    return getConnectBoss(eliteList)
end

local function collectChest()
    if not character then
        return
    end
    local CollectionService = game:GetService("CollectionService")
    local Position = character:GetPivot().Position
    local Chests = CollectionService:GetTagged("_ChestTagged")
    local Distance, Nearest = math.huge, nil
    for i = 1, #Chests do
        local Chest = Chests[i]
        local Magnitude = (Chest:GetPivot().Position - Position).Magnitude
        if not SelectedIsland or Chest:IsDescendantOf(SelectedIsland) then
            if not Chest:GetAttribute("IsDisabled") and Magnitude < Distance then
                Distance = Magnitude
                Nearest = Chest
            end
        end
    end

    if not Nearest or not Nearest.Parent then return end

    if Nearest then
        tween(Nearest:GetPivot(), true)
        humanoid.Jump = true
    end
end

local function getBlackPack(item)
    return player.Backpack:FindFirstChild(item) or character:FindFirstChild(item)
end

local function hasCup()
    return getBlackPack("God's Chalice")
end

local function hasChalice()
    return getBlackPack("Sweet Chalice")
end

local function farmCocoa()
    targetMons = {"Cocoa Warrior", "Chocolate Bar Battler"}
    pcall(function()
        local anemy = getConnectEnemy(targetMons)
        local _anemyPos;
        if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
            _anemyPos = anemy.Position
        else
            _anemyPos = nil
        end
        repeat wait()
            tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0),false)
            equipTool("Melee")
            spawn(function()
                bringMob(anemy)
            end)
            attCD = nil
        until anemy.Humanoid.Health <= 0 or not anemy
        -- isTweening = false
    end)
end

local function getCup()
    local Elite = getElite()

    if isEliteSpawn() and Elite then
        getEliteQuest()
        
        pcall(function()
            repeat wait()
                if (Elite and Elite:FindFirstChild("Humanoid") and Elite:FindFirstChild("Humanoid").Health > 0) then
                    tween(CFrame.new(Elite:FindFirstChild("HumanoidRootPart").Position) * CFrame.new(0,30,0), false)
                    equipTool("Melee")
                    attCD = nil
                else
                    return
                end
            until not Elite
        end)

        wait(0.5)
        isTweening = false
    elseif getgenv().Configs["Mode"] == "mir" then
        local itemList = {{name = "Cocoa", id = 599}}
        local count = checkItem(itemList)

        if count < 10 then
            farmCocoa()
        else
            collectChest()
        end
    else
        collectChest()
    end
end

local function getDgQuest()
    local text = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("CakePrinceSpawner")
    local quantity = string.match(text, "%d+")
    return (tonumber(quantity) or 0)
end

local function doDgQuest() -- ทำเควสตีมอนให้ครบ 500
    local targetMons = {"Cookie Crafter", "Cake Guard", "Baking Staff", "Head Baker"}
    pcall(function()
        if getDgQuest() > 0 then
            local anemy = getConnectEnemy(targetMons)
            local _anemyPos;
            if anemy:IsA("Part") then -- หาตำแหน่งที่แท้จริงเด้อ
                _anemyPos = anemy.Position
            else
                _anemyPos = nil
            end
            repeat wait()
                tween(CFrame.new(_anemyPos or anemy.HumanoidRootPart.Position) * CFrame.new(0,30,0),false)
                equipTool("Melee")
                spawn(function()
                    bringMob(anemy)
                end)
                attCD = nil
            until anemy.Humanoid.Health <= 0 or not anemy
            -- isTweening = false
        end
    end)
end

local function attackDoughKing()

    local targetBoss = getConnectBoss({"Dough King"})

    if targetBoss then
        repeat wait()

            if targetBoss and targetBoss:FindFirstChild("Humanoid") then
                tween(CFrame.new(targetBoss.HumanoidRootPart.Position) * CFrame.new(0,30,0), false)
                equipTool("Melee")
                attCD = nil
            else
                break
            end

        until not targetBoss or humanoid.Health <= 0
        isTweening = false
    end

end

if getgenv().Configs["Mode"] == "mir" then
    -- main
    while getgenv().Flags["Main"] do wait()

        if getConnectBoss({"Dough King"}) then
            attackDoughKing()
        elseif hasChalice() then
            if getDgQuest() > 0 then
                doDgQuest()
            else
                equipTool("Sweet Chalice")
                task.wait(1)
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("CakePrinceSpawner", true)
            end
        elseif hasCup() then -- มีถ้วย แต่ยังไม่มีของคราฟถ้วยเสกบอส
            local itemList = {{name = "Cocoa", id = 599}}
            local count = checkItem(itemList)
            if hasCup() and count >= 10 then
                ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_"):InvokeServer("SweetChaliceNpc") -- คราฟถ้วย
            else
                farmCocoa()
            end
        elseif (not hasCup() and not hasChalice()) then -- ถ้าไม่มีถ้วยเลยจะเข้าเงื่อนไขนี้
            getCup()
        end

        -- isTweening = false

    end

    -- farm
    while getgenv().Flags["Farm"] do wait()

        if getConnectBoss({"Dough King"}) then
            attackDoughKing()
        elseif getDgQuest() > 50 then
            doDgQuest()
        else
            tween(CFrame.new(-2104.912841796875, 37.779563903808594, -11901.9716796875), true)
        end

    end
end

local function getAllowPad() -- คืนค่า pad สีที่ยังไม่ได้เหยียบ
    local allowedPad = {}

    if not workspace.Map:FindFirstChild("Boat Castle") then 
        tween(CFrame.new(-5454.80615234375, 1088.70654296875, -2734.853271484375), true)
        return
    end

    for _, busoPad in pairs(workspace.Map["Boat Castle"].Summoner.Circle:GetChildren()) do
        if busoPad:IsA("Part") then
            local color = {
                ["Really red"] = "Pure Red", -- สีแดง
                ["Hot pink"] = "Winter Sky", -- สีชมพู
                ["Oyster"] = "Snow White" -- สีขาว
            }
            local isActive = (busoPad.Part.BrickColor.Name == "Lime green")
            if not isActive then
                allowedPad[busoPad.BrickColor.Name] = {
                    ["Position"] = busoPad.Position,
                    ["Color"] = color[busoPad.BrickColor.Name]
                }
            end
        end
    end

    if not next(allowedPad) then
        return
    end

    return allowedPad

end

local function equipBusoColor(color)
    local args = {
        {
            StorageName = color,
            Type = "AuraSkin",
            Context = "Equip"
        }
    }
    game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("Net"):WaitForChild("RF/FruitCustomizerRF"):InvokeServer(unpack(args))
end

local function tapBusoColor()
    local allowedPad = getAllowPad()

    for key, value in pairs(allowedPad) do
        equipBusoColor(value["Color"])
        tween(CFrame.new(value["Position"]), true)
        wait(0.2)
    end

end

local function attackRipIndra()
    local targetBoss = getConnectBoss({"rip_indra True Form"})

    if targetBoss then
        repeat wait()

            if targetBoss and targetBoss:FindFirstChild("Humanoid") then
                tween(CFrame.new(targetBoss.HumanoidRootPart.Position) * CFrame.new(0,30,0), false)
                equipTool("Melee")
                attCD = 0.5
            else
                break
            end

        until not targetBoss or humanoid.Health <= 0
        isTweening = false
    end
end

if getgenv().Configs["Mode"] == "valk" then
    -- main
    while getgenv().Flags["Main"] do wait()

        if getConnectBoss({"rip_indra True Form"}) then
            attackRipIndra()
        elseif hasCup() then -- มีถ้วย
            if getAllowPad() then
                tapBusoColor()
            else
                equipTool("God's Chalice")
                tween(CFrame.new(-5561.0708, 314.143372, -2663.10645, -0.294572771, 4.43978053e-07, 0.955629051, 2.37664494e-06, 1, 2.68008648e-07, -0.955629051, 2.35013886e-06, -0.294572771), true)
            end
        elseif not hasCup() then -- ถ้าไม่มีถ้วยเลยจะเข้าเงื่อนไขนี้
            getCup()
        end

    end

    -- farm
    while getgenv().Flags["Farm"] do wait()

        if getConnectBoss({"rip_indra True Form"}) then
            attackRipIndra()
        else
            tween(CFrame.new(-5454.80615234375, 1088.70654296875, -2734.853271484375), true)
        end

    end
end