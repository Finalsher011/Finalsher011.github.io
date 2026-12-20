--!strict
-- FEZYN ROBLOX ARCHITECT - Server Runtime v0.2
-- Instale como Script em ServerScriptService.
-- Interface: LocalScript em StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MAX_NPCS = 20
local MAX_BUILDS = 60
local REQUEST_COOLDOWN = 1.5
local MAX_MESSAGE_LENGTH = 240

-- Em jogos de grupo, adicione seu UserId: [SEU_USER_ID] = true
local ADMIN_USER_IDS: {[number]: boolean} = {}

local function getFolder(parent: Instance, name: string): Folder
    local existing = parent:FindFirstChild(name)
    if existing and existing:IsA("Folder") then
        return existing
    end
    if existing then existing:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = parent
    return folder
end

local remotesFolder = getFolder(ReplicatedStorage, "FEZYN_Remotes")

local function getRemote(name: string): RemoteEvent
    local existing = remotesFolder:FindFirstChild(name)
    if existing and existing:IsA("RemoteEvent") then return existing end
    if existing then existing:Destroy() end
    local remote = Instance.new("RemoteEvent")
    remote.Name = name
    remote.Parent = remotesFolder
    return remote
end

local buildRequest = getRemote("BuildRequest")
local buildResponse = getRemote("BuildResponse")
local npcFolder = getFolder(Workspace, "FEZYN_NPCs")
local buildFolder = getFolder(Workspace, "FEZYN_Builds")
local lastRequestAt: {[number]: number} = {}

local function isAuthorized(player: Player): boolean
    if RunService:IsStudio() then return true end
    if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
    return ADMIN_USER_IDS[player.UserId] == true
end

local function reply(player: Player, requestId: number, success: boolean, message: string)
    buildResponse:FireClient(player, requestId, success, message)
end

local function countModels(folder: Folder): number
    local total = 0
    for _, item in folder:GetChildren() do
        if item:IsA("Model") then total += 1 end
    end
    return total
end

local function trim(value: string): string
    value = string.gsub(value, "^%s+", "")
    value = string.gsub(value, "%s+$", "")
    return value
end

local function extractName(message: string): string
    local lowered = string.lower(message)
    local markers = {"chamado%s+", "chamada%s+", "com nome%s+", "nome%s+"}
    for _, marker in markers do
        local _, finish = string.find(lowered, marker)
        if finish then
            local candidate = trim(string.sub(message, finish + 1))
            candidate = string.gsub(candidate, "[%p]+$", "")
            if candidate ~= "" then return string.sub(candidate, 1, 32) end
        end
    end
    return "FEZYN_NPC"
end

local function getPlayerRoot(player: Player): BasePart?
    local character = player.Character
    if not character then return nil end
    local root = character:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then return root end
    return nil
end

local function createNPC(player: Player, message: string, requestId: number)
    if countModels(npcFolder) >= MAX_NPCS then
        reply(player, requestId, false, "Limite de 20 NPCs atingido. Remova algum antes de criar outro.")
        return
    end

    local lowered = string.lower(message)
    local rig = if string.find(lowered, "r6") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
    local npcName = extractName(message)
    local description = Instance.new("HumanoidDescription")
    local ok, result = pcall(function()
        return Players:CreateHumanoidModelFromDescriptionAsync(description, rig)
    end)
    description:Destroy()

    if not ok or typeof(result) ~= "Instance" or not result:IsA("Model") then
        reply(player, requestId, false, "Não consegui gerar esse NPC. Tente novamente.")
        warn("[FEZYN] Falha ao criar NPC:", result)
        return
    end

    local npc = result :: Model
    npc.Name = npcName
    local root = getPlayerRoot(player)
    local spawnCFrame = if root then root.CFrame * CFrame.new(8, 0, 0) else CFrame.new(0, 5, 0)
    npc:PivotTo(spawnCFrame)
    npc:SetAttribute("FEZYN_CreatedBy", player.UserId)
    npc.Parent = npcFolder

    local humanoid = npc:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.DisplayName = npcName
        humanoid.Health = humanoid.MaxHealth
    end
    reply(player, requestId, true, ("NPC %s (%s) criado perto de você."):format(npcName, rig.Name))
end

local function createBuild(player: Player, kind: string, requestId: number)
    if #buildFolder:GetChildren() >= MAX_BUILDS then
        reply(player, requestId, false, "Limite de 60 construções atingido. Remova alguma antes de continuar.")
        return
    end

    local part: BasePart
    if kind == "rampa" then
        part = Instance.new("WedgePart")
    else
        part = Instance.new("Part")
    end

    local offsetY = -1
    if kind == "plataforma" then
        part.Size = Vector3.new(14, 1, 14)
        offsetY = -3
        part.Name = "FEZYN_Plataforma"
    elseif kind == "bloco" then
        part.Size = Vector3.new(4, 4, 4)
        part.Name = "FEZYN_Bloco"
    elseif kind == "parede" then
        part.Size = Vector3.new(12, 8, 1)
        part.Name = "FEZYN_Parede"
    elseif kind == "esfera" then
        part.Size = Vector3.new(4, 4, 4)
        part.Name = "FEZYN_Esfera"
        if part:IsA("Part") then part.Shape = Enum.PartType.Ball end
    elseif kind == "rampa" then
        part.Size = Vector3.new(10, 2, 8)
        part.Name = "FEZYN_Rampa"
    else
        part:Destroy()
        reply(player, requestId, false, "Tipo de construção não permitido.")
        return
    end

    part.Anchored = true
    part.CanCollide = true
    part.Material = Enum.Material.SmoothPlastic
    part.Color = Color3.fromRGB(35, 190, 210)
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part:SetAttribute("FEZYN_CreatedBy", player.UserId)

    local root = getPlayerRoot(player)
    part.CFrame = if root then root.CFrame * CFrame.new(0, offsetY, -10) else CFrame.new(0, 3, -10)
    part.Parent = buildFolder
    reply(player, requestId, true, ("Construção criada: %s. Ela apareceu à sua frente."):format(kind))
end

local function hasCreationVerb(lowered: string): boolean
    return string.find(lowered, "crie") ~= nil
        or string.find(lowered, "criar") ~= nil
        or string.find(lowered, "cria") ~= nil
        or string.find(lowered, "construa") ~= nil
        or string.find(lowered, "construir") ~= nil
        or string.find(lowered, "faz") ~= nil
        or string.find(lowered, "faca") ~= nil
        or string.find(lowered, "faça") ~= nil
        or string.find(lowered, "gere") ~= nil
        or string.find(lowered, "spawn") ~= nil
end

local function processPrompt(player: Player, prompt: string, requestId: number)
    local lowered = string.lower(prompt)
    if string.find(lowered, "ajuda") or string.find(lowered, "help") then
        reply(player, requestId, true, "Posso criar NPC R6/R15 com nome, plataforma, bloco, parede, esfera ou rampa. Ex.: 'crie um NPC R15 chamado Guarda' ou 'construa uma plataforma'.")
        return
    end

    if not hasCreationVerb(lowered) then
        reply(player, requestId, false, "Comece o pedido com 'crie' ou 'construa'. Digite 'ajuda' para ver exemplos.")
        return
    end

    if string.find(lowered, "npc") or string.find(lowered, "boneco") or string.find(lowered, "personagem") then
        createNPC(player, prompt, requestId)
        return
    end

    local buildKind: string? = nil
    if string.find(lowered, "plataforma") then
        buildKind = "plataforma"
    elseif string.find(lowered, "bloco") or string.find(lowered, "cubo") then
        buildKind = "bloco"
    elseif string.find(lowered, "parede") then
        buildKind = "parede"
    elseif string.find(lowered, "esfera") or string.find(lowered, "bola") then
        buildKind = "esfera"
    elseif string.find(lowered, "rampa") then
        buildKind = "rampa"
    end

    if buildKind then
        createBuild(player, buildKind, requestId)
        return
    end

    reply(player, requestId, false, "Ainda não reconheço esse tipo. Por enquanto: NPC R6/R15, plataforma, bloco, parede, esfera e rampa. Digite 'ajuda'.")
end

buildRequest.OnServerEvent:Connect(function(player: Player, requestId: any, prompt: any)
    local safeId = if typeof(requestId) == "number" then requestId else 0
    if typeof(prompt) ~= "string" then
        reply(player, safeId, false, "Pedido inválido.")
        return
    end
    if not isAuthorized(player) then
        reply(player, safeId, false, "Acesso restrito ao criador do jogo. Em jogos de grupo, configure seu UserId em ADMIN_USER_IDS.")
        return
    end
    if #prompt == 0 or #prompt > MAX_MESSAGE_LENGTH then
        reply(player, safeId, false, "Escreva um pedido de 1 a 240 caracteres.")
        return
    end

    local now = os.clock()
    local previous = lastRequestAt[player.UserId] or 0
    if now - previous < REQUEST_COOLDOWN then
        reply(player, safeId, false, "Aguarde um instante antes de enviar outro pedido.")
        return
    end
    lastRequestAt[player.UserId] = now

    task.spawn(function()
        local ok, err = pcall(processPrompt, player, prompt, safeId)
        if not ok then
            warn("[FEZYN] Erro ao processar pedido:", err)
            reply(player, safeId, false, "Ocorreu um erro ao processar o pedido.")
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    lastRequestAt[player.UserId] = nil
end)

print("[FEZYN] ROBLOX ARCHITECT v0.2 iniciado. Chat construtor pronto.")