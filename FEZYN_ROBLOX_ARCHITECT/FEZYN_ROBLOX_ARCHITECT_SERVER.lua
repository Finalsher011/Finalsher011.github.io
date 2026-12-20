--!strict
-- FEZYN ROBLOX ARCHITECT - Server Runtime v0.1
-- Instale como Script em ServerScriptService.
-- Comandos no chat: /fezyn npc R6 Guarda | /fezyn npc R15 Soldado
-- Este arquivo cria NPCs no SEU proprio jogo; nao usa APIs de executor.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local FOLDER_NAME = "FEZYN_NPCs"
local MAX_NPCS = 20
local SPAWN_DISTANCE = 12

local npcFolder = Workspace:FindFirstChild(FOLDER_NAME)
if not npcFolder then
    npcFolder = Instance.new("Folder")
    npcFolder.Name = FOLDER_NAME
    npcFolder.Parent = Workspace
end

local function countNPCs(): number
    local count = 0
    for _, child in npcFolder:GetChildren() do
        if child:IsA("Model") then count += 1 end
    end
    return count
end

local function spawnNPC(player: Player, rigText: string, npcName: string)
    if countNPCs() >= MAX_NPCS then
        warn("[FEZYN] Limite de NPCs atingido.")
        return
    end

    local rig = if string.upper(rigText) == "R6" then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
    local description = Instance.new("HumanoidDescription")

    local ok, modelOrError = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, rig)
    end)
    description:Destroy()

    if not ok or typeof(modelOrError) ~= "Instance" or not modelOrError:IsA("Model") then
        warn("[FEZYN] Nao foi possivel criar o NPC:", modelOrError)
        return
    end

    local npc = modelOrError
    npc.Name = string.sub(npcName, 1, 32)
    npc.Parent = npcFolder

    local character = player.Character
    local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
    local npcRoot = npc:FindFirstChild("HumanoidRootPart")

    if playerRoot and playerRoot:IsA("BasePart") and npcRoot and npcRoot:IsA("BasePart") then
        npc:PivotTo(playerRoot.CFrame * CFrame.new(SPAWN_DISTANCE, 0, 0))
    else
        npc:PivotTo(CFrame.new(0, 5, 0))
    end

    local humanoid = npc:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.DisplayName = npc.Name
        humanoid.Health = humanoid.MaxHealth
    end

    print(("[FEZYN] NPC %s (%s) criado por %s"):format(npc.Name, rig.Name, player.Name))
end

local function handleCommand(player: Player, message: string)
    local args = string.split(message, " ")
    if string.lower(args[1] or "") ~= "/fezyn" then return end
    if string.lower(args[2] or "") ~= "npc" then
        warn("[FEZYN] Uso: /fezyn npc R6 Nome ou /fezyn npc R15 Nome")
        return
    end

    local rig = string.upper(args[3] or "R15")
    if rig ~= "R6" and rig ~= "R15" then
        warn("[FEZYN] Rig deve ser R6 ou R15.")
        return
    end

    local name = table.concat(args, " ", 4)
    if name == "" then name = "FEZYN_NPC" end
    spawnNPC(player, rig, name)
end

local function connectPlayer(player: Player)
    player.Chatted:Connect(function(message)
        handleCommand(player, message)
    end)
end

Players.PlayerAdded:Connect(connectPlayer)
for _, player in Players:GetPlayers() do
    connectPlayer(player)
end

print("[FEZYN] Runtime carregado. Use /fezyn npc R15 Guarda no chat.")