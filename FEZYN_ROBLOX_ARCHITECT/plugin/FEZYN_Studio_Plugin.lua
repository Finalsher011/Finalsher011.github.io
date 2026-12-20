--!strict
-- FEZYN AI Studio Plugin v1.0.0
-- Plugin autorizado para editar o DataModel do projeto aberto no Roblox Studio.
-- Nao executa loadstring nem codigo arbitrario. Apenas aplica operacoes permitidas.

local HttpService = game:GetService("HttpService")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ScriptEditorService = game:GetService("ScriptEditorService")
local RunService = game:GetService("RunService")

local VERSION = "1.0.0"
local DEFAULT_URL = "http://127.0.0.1:32145"
local ALLOWED_ROOTS: {[string]: boolean} = {
    Workspace = true,
    ReplicatedStorage = true,
    ServerScriptService = true,
    ServerStorage = true,
    StarterGui = true,
    StarterPack = true,
    StarterPlayer = true,
}
local SCRIPT_CLASSES: {[string]: boolean} = {
    Script = true,
    LocalScript = true,
    ModuleScript = true,
}
local MAX_OBJECTS = 2500
local MAX_SCRIPTS = 70
local MAX_TOTAL_SOURCE = 140000
local alive = true
local polling = false
local lastScanAt = 0
local cachedSnapshot: any = nil

local baseUrl = tostring(plugin:GetSetting("FEZYN_BridgeUrl") or DEFAULT_URL)
local bridgeToken = tostring(plugin:GetSetting("FEZYN_BridgeToken") or "")

local function trim(value: string): string
    return string.match(value, "^%s*(.-)%s*$") or ""
end

local function setStatus(label: TextLabel, message: string, isError: boolean?)
    label.Text = message
    label.TextColor3 = if isError then Color3.fromRGB(235, 150, 150) else Color3.fromRGB(195, 202, 211)
end

local function make(className: string, properties: {[string]: any}, parent: Instance): Instance
    local object = Instance.new(className)
    for key, value in properties do
        (object :: any)[key] = value
    end
    object.Parent = parent
    return object
end

local toolbar = plugin:CreateToolbar("FEZYN AI")
local toolbarButton = toolbar:CreateButton("FEZYNArchitect", "Abrir FEZYN AI Architect", "")
toolbarButton.ClickableWhenViewportHidden = true

local widgetInfo = DockWidgetPluginGuiInfo.new(
    Enum.InitialDockState.Right,
    false,
    false,
    390,
    560,
    320,
    420
)
local widget = plugin:CreateDockWidgetPluginGuiAsync("FEZYN_AI_ARCHITECT", widgetInfo)
widget.Title = "FEZYN AI Architect"
widget.Name = "FEZYN_AI_ARCHITECT"

local root = make("Frame", {
    Name = "Root",
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(18, 20, 25),
    BorderSizePixel = 0,
}, widget) :: Frame

local title = make("TextLabel", {
    Position = UDim2.fromOffset(14, 12),
    Size = UDim2.new(1, -28, 0, 28),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "FEZYN  /  STUDIO BRIDGE",
    TextColor3 = Color3.fromRGB(240, 242, 245),
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root) :: TextLabel

make("TextLabel", {
    Position = UDim2.fromOffset(14, 42),
    Size = UDim2.new(1, -28, 0, 34),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Conecta este Studio ao aplicativo FEZYN local.",
    TextColor3 = Color3.fromRGB(150, 158, 169),
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

local urlLabel = make("TextLabel", {
    Position = UDim2.fromOffset(14, 86),
    Size = UDim2.new(1, -28, 0, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    Text = "ENDERECO LOCAL",
    TextColor3 = Color3.fromRGB(185, 191, 200),
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

local urlBox = make("TextBox", {
    Position = UDim2.fromOffset(14, 108),
    Size = UDim2.new(1, -28, 0, 34),
    BackgroundColor3 = Color3.fromRGB(30, 33, 40),
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Font = Enum.Font.Code,
    Text = baseUrl,
    TextColor3 = Color3.fromRGB(232, 235, 240),
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root) :: TextBox
make("UICorner", {CornerRadius = UDim.new(0, 7)}, urlBox)
make("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, urlBox)

local tokenLabel = make("TextLabel", {
    Position = UDim2.fromOffset(14, 150),
    Size = UDim2.new(1, -28, 0, 18),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    Text = "TOKEN DE PAREAMENTO",
    TextColor3 = Color3.fromRGB(185, 191, 200),
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root)

local tokenBox = make("TextBox", {
    Position = UDim2.fromOffset(14, 172),
    Size = UDim2.new(1, -28, 0, 34),
    BackgroundColor3 = Color3.fromRGB(30, 33, 40),
    BorderSizePixel = 0,
    ClearTextOnFocus = false,
    Font = Enum.Font.Code,
    Text = bridgeToken,
    TextColor3 = Color3.fromRGB(232, 235, 240),
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, root) :: TextBox
make("UICorner", {CornerRadius = UDim.new(0, 7)}, tokenBox)
make("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, tokenBox)

local function makeButton(name: string, caption: string, position: UDim2, width: number): TextButton
    local button = make("TextButton", {
        Name = name,
        Position = position,
        Size = UDim2.new(0, width, 0, 34),
        BackgroundColor3 = Color3.fromRGB(225, 229, 235),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamSemibold,
        Text = caption,
        TextColor3 = Color3.fromRGB(20, 23, 28),
        TextSize = 11,
        AutoButtonColor = true,
    }, root) :: TextButton
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, button)
    return button
end

local saveButton = makeButton("Save", "SALVAR CONEXAO", UDim2.fromOffset(14, 218), 150)
local scanButton = makeButton("Scan", "ANALISAR PROJETO", UDim2.new(1, -164, 0, 218), 150)

local status = make("TextLabel", {
    Position = UDim2.fromOffset(14, 263),
    Size = UDim2.new(1, -28, 0, 42),
    BackgroundColor3 = Color3.fromRGB(26, 29, 35),
    BorderSizePixel = 0,
    Font = Enum.Font.Gotham,
    Text = "Aguardando configuracao. O bridge local precisa estar aberto.",
    TextColor3 = Color3.fromRGB(195, 202, 211),
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, root) :: TextLabel
make("UICorner", {CornerRadius = UDim.new(0, 8)}, status)
make("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, status)

local info = make("TextLabel", {
    Position = UDim2.fromOffset(14, 316),
    Size = UDim2.new(1, -28, 1, -330),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "O plugin analisa nomes, hierarquia e fontes de scripts.\n\nAs alteracoes sao aplicadas somente no modo Edit.\n\nScripts criados ou atualizados entram no historico Undo/Redo do Studio.\n\nO plugin nao altera servidores publicados nem executa codigo arbitrario.",
    TextColor3 = Color3.fromRGB(145, 153, 164),
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
}, root) :: TextLabel

local function localAddressOnly(value: string): boolean
    return string.match(value, "^http://127%.0%.0%.1:%d+$") ~= nil
        or string.match(value, "^http://localhost:%d+$") ~= nil
end

local function request(method: string, route: string, body: any?): (boolean, any)
    if not localAddressOnly(baseUrl) then
        return false, "Por seguranca, o plugin aceita somente localhost ou 127.0.0.1."
    end
    if bridgeToken == "" then
        return false, "Informe o token gerado pelo FEZYN Bridge."
    end

    local requestOptions: {[string]: any} = {
        Url = baseUrl .. route,
        Method = method,
        Headers = {
            ["Content-Type"] = "application/json",
            ["Authorization"] = "Bearer " .. bridgeToken,
        },
    }
    if body ~= nil then requestOptions.Body = HttpService:JSONEncode(body) end

    local ok, result = pcall(function()
        return HttpService:RequestAsync(requestOptions)
    end)
    if not ok then
        return false, "Falha HTTP: " .. tostring(result)
    end
    if not result.Success then
        return false, "HTTP " .. tostring(result.StatusCode) .. ": " .. string.sub(result.Body or "", 1, 300)
    end

    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(result.Body)
    end)
    if not decodedOk then return false, "O bridge retornou JSON invalido." end
    return true, decoded
end

local function isScript(instance: Instance): boolean
    return instance:IsA("LuaSourceContainer")
end

local function scanProject(): any
    local snapshot = {
        name = game.Name,
        placeId = game.PlaceId,
        universeId = game.GameId,
        isRunning = RunService:IsRunning(),
        objectCount = 0,
        objects = {},
        scripts = {},
        sourceBytes = 0,
        truncated = false,
    }

    local roots = {
        "Workspace",
        "ReplicatedStorage",
        "ServerScriptService",
        "ServerStorage",
        "StarterGui",
        "StarterPack",
        "StarterPlayer",
    }

    local function visit(instance: Instance, objectPath: string, depth: number)
        if snapshot.objectCount >= MAX_OBJECTS then
            snapshot.truncated = true
            return
        end
        snapshot.objectCount += 1

        if #snapshot.objects < MAX_OBJECTS then
            table.insert(snapshot.objects, {
                path = objectPath,
                className = instance.ClassName,
            })
        end

        if isScript(instance) and #snapshot.scripts < MAX_SCRIPTS then
            local entry: {[string]: any} = {
                path = objectPath,
                className = instance.ClassName,
            }
            local sourceOk, source = pcall(function()
                return ScriptEditorService:GetEditorSource(instance :: LuaSourceContainer)
            end)
            if sourceOk and typeof(source) == "string" then
                local byteCount = #source
                if byteCount <= 24000 and snapshot.sourceBytes + byteCount <= MAX_TOTAL_SOURCE then
                    entry.source = source
                    snapshot.sourceBytes += byteCount
                else
                    entry.sourceTruncated = true
                    snapshot.truncated = true
                end
            else
                entry.sourceUnavailable = true
            end
            table.insert(snapshot.scripts, entry)
        elseif isScript(instance) then
            snapshot.truncated = true
        end

        if depth >= 18 then
            snapshot.truncated = true
            return
        end
        for _, child in instance:GetChildren() do
            if snapshot.objectCount >= MAX_OBJECTS then
                snapshot.truncated = true
                break
            end
            visit(child, objectPath .. "/" .. child.Name, depth + 1)
        end
    end

    for _, rootName in roots do
        local service = game:GetService(rootName)
        visit(service, rootName, 0)
    end

    return snapshot
end

local function reportProject(): boolean
    local snapshot = scanProject()
    cachedSnapshot = snapshot
    local ok, result = request("POST", "/api/plugin/register", {
        pluginVersion = VERSION,
        snapshot = snapshot,
    })
    if not ok then
        setStatus(status, tostring(result), true)
        return false
    end
    lastScanAt = os.clock()
    local mode = if snapshot.isRunning then "Play ativo: somente leitura" else "Modo Edit: pronto para aplicar"
    setStatus(status, ("Conectado | %d objetos | %d scripts | %s"):format(
        snapshot.objectCount,
        #snapshot.scripts,
        mode
    ), false)
    info.Text = ("Projeto: %s\nPlaceId: %d\nScripts analisados: %d\nObjetos inventariados: %d\nFontes lidas: %d bytes\n\n%s"):format(
        snapshot.name,
        snapshot.placeId,
        #snapshot.scripts,
        snapshot.objectCount,
        snapshot.sourceBytes,
        if snapshot.truncated then "Inventario limitado por seguranca e tamanho." else "Inventario completo dentro dos limites."
    )
    return true
end

local function splitPath(value: string): {string}
    local parts = string.split(value, "/")
    assert(#parts >= 2 and #parts <= 12, "Caminho de instancia invalido.")
    assert(ALLOWED_ROOTS[parts[1]] == true, "Servico raiz nao permitido.")
    for _, part in parts do
        assert(string.match(part, "^[%w_%-]+$") ~= nil and #part <= 64, "Nome de objeto invalido no caminho.")
    end
    return parts
end

local function resolveParent(parts: {string}): Instance
    local parent = game:GetService(parts[1])
    for index = 2, #parts - 1 do
        local name = parts[index]
        local child = parent:FindFirstChild(name)
        if child then
            assert(child:IsA("Folder"), "O caminho intermediario existe e nao e uma Folder: " .. child:GetFullName())
            parent = child
        else
            local folder = Instance.new("Folder")
            folder.Name = name
            folder.Parent = parent
            parent = folder
        end
    end
    return parent
end

local function applyScriptOperation(operation: any): string
    local parts = splitPath(operation.path)
    local className = tostring(operation.className or "")
    assert(SCRIPT_CLASSES[className] == true, "Classe de script nao permitida.")
    assert(typeof(operation.source) == "string" and #operation.source > 0 and #operation.source <= 120000, "Fonte de script invalida ou muito grande.")

    local parent = resolveParent(parts)
    local name = parts[#parts]
    local existing = parent:FindFirstChild(name)

    if operation.mode == "create" then
        assert(existing == nil, "O objeto ja existe. O plugin nao sobrescreve criacoes: " .. operation.path)
        local target = Instance.new(className) :: LuaSourceContainer
        target.Name = name
        target.Parent = parent
        ScriptEditorService:UpdateSourceAsync(target, function(_oldSource)
            return operation.source
        end)
        return "Criado " .. operation.path
    end

    assert(operation.mode == "update", "Modo de operacao desconhecido.")
    assert(existing ~= nil, "O script a atualizar nao existe: " .. operation.path)
    assert(existing:IsA("LuaSourceContainer"), "O destino existente nao e um script Luau.")
    assert(existing.ClassName == className, "A classe atual nao corresponde a classe proposta.")
    assert(typeof(operation.expectedSource) == "string", "Atualizacao sem versao original de seguranca.")

    local target = existing :: LuaSourceContainer
    local currentSource = ScriptEditorService:GetEditorSource(target)
    assert(currentSource == operation.expectedSource, "O script mudou desde a analise. Atualize o inventario e revise a proposta novamente.")

    ScriptEditorService:UpdateSourceAsync(target, function(oldSource)
        if oldSource ~= operation.expectedSource then
            return nil
        end
        return operation.source
    end)
    return "Atualizado " .. operation.path
end

local function readVector(value: any, minimum: number, maximum: number, fallback: Vector3): Vector3
    assert(typeof(value) == "table", "Vetor invalido.")
    local x = if typeof(value.x) == "number" then value.x else fallback.X
    local y = if typeof(value.y) == "number" then value.y else fallback.Y
    local z = if typeof(value.z) == "number" then value.z else fallback.Z
    assert(x == x and y == y and z == z, "Vetor contem NaN.")
    assert(math.abs(x) <= maximum and math.abs(y) <= maximum and math.abs(z) <= maximum, "Vetor fora do limite.")
    assert(x >= minimum and y >= minimum and z >= minimum, "Vetor abaixo do limite.")
    return Vector3.new(x, y, z)
end

local function applyObjectOperation(operation: any): string
    local parts = splitPath(operation.path)
    local parent = resolveParent(parts)
    local name = parts[#parts]
    assert(parent:FindFirstChild(name) == nil, "O objeto ja existe: " .. operation.path)

    if operation.type == "createFolder" then
        local folder = Instance.new("Folder")
        folder.Name = name
        folder.Parent = parent
        return "Criada pasta " .. operation.path
    end

    if operation.type == "createRemoteEvent" then
        local remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = parent
        return "Criado RemoteEvent " .. operation.path
    end

    if operation.type == "createPart" then
        local shape = tostring(operation.shape or "Block")
        assert(shape == "Block" or shape == "Ball" or shape == "Cylinder" or shape == "Wedge", "Formato de Part nao permitido.")
        local materialName = tostring(operation.material or "SmoothPlastic")
        local allowedMaterials = {
            SmoothPlastic = true,
            Plastic = true,
            Neon = true,
            Metal = true,
            Glass = true,
            Wood = true,
            Concrete = true,
        }
        assert(allowedMaterials[materialName] == true, "Material nao permitido.")

        local size = readVector(operation.size, 1, 200, Vector3.new(4, 1, 4))
        local position = readVector(operation.position, -10000, 10000, Vector3.new(0, 5, 0))
        local color = readVector(operation.color, 0, 1, Vector3.new(0.75, 0.77, 0.82))

        local part: BasePart
        if shape == "Wedge" then
            part = Instance.new("WedgePart")
        else
            local normalPart = Instance.new("Part")
            normalPart.Shape = if shape == "Ball" then Enum.PartType.Ball
                elseif shape == "Cylinder" then Enum.PartType.Cylinder
                else Enum.PartType.Block
            part = normalPart
        end
        part.Name = name
        part.Size = size
        part.CFrame = CFrame.new(position)
        part.Anchored = true
        part.CanCollide = operation.canCollide ~= false
        part.Material = Enum.Material[materialName]
        part.Color = Color3.new(color.X, color.Y, color.Z)
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part:SetAttribute("FEZYN_Generated", true)
        part.Parent = parent
        return "Criada Part " .. operation.path
    end

    error("Tipo de objeto nao permitido: " .. tostring(operation.type))
end

local function applyOperation(operation: any): string
    assert(typeof(operation) == "table", "Operacao invalida.")
    if operation.type == "upsertScript" then
        return applyScriptOperation(operation)
    end
    if operation.type == "createFolder" or operation.type == "createRemoteEvent" or operation.type == "createPart" then
        return applyObjectOperation(operation)
    end
    error("Tipo de operacao nao permitido: " .. tostring(operation.type))
end

local function applyJob(job: any)
    if RunService:IsRunning() then
        setStatus(status, "Pare o Play Test e volte ao modo Edit antes de aplicar alteracoes.", true)
        request("POST", "/api/plugin/result", {
            jobId = job.id,
            success = false,
            message = "Operacao recusada: o Studio esta em Play/Test. Nenhuma alteracao foi aplicada.",
            operations = {},
        })
        return
    end

    local recordingId = ChangeHistoryService:TryBeginRecording("FEZYN_AI_Apply", "FEZYN AI - aplicar alteracoes")
    if not recordingId then
        request("POST", "/api/plugin/result", {
            jobId = job.id,
            success = false,
            message = "O Studio nao permitiu iniciar o registro Undo/Redo. Verifique se existe outra gravacao em andamento.",
            operations = {},
        })
        setStatus(status, "Nao foi possivel iniciar o historico Undo/Redo.", true)
        return
    end

    local results = {}
    local ok, failure = pcall(function()
        assert(typeof(job.operations) == "table" and #job.operations > 0 and #job.operations <= 12, "Lote de operacoes invalido.")
        for _, operation in job.operations do
            table.insert(results, applyOperation(operation))
        end
    end)

    if ok then
        local finishOk, finishError = pcall(function()
            ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Commit)
        end)
        if not finishOk then
            ok = false
            failure = finishError
            pcall(function()
                ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Cancel)
            end)
        end
    else
        pcall(function()
            ChangeHistoryService:FinishRecording(recordingId, Enum.FinishRecordingOperation.Cancel)
        end)
    end

    if ok then
        setStatus(status, "Aplicado no Studio: " .. table.concat(results, " | "), false)
        request("POST", "/api/plugin/result", {
            jobId = job.id,
            success = true,
            message = "Alteracoes aplicadas no DataModel do Roblox Studio.",
            operations = results,
        })
        reportProject()
    else
        setStatus(status, "Falha. O lote foi cancelado: " .. tostring(failure), true)
        request("POST", "/api/plugin/result", {
            jobId = job.id,
            success = false,
            message = "Lote cancelado e revertido pelo ChangeHistoryService: " .. tostring(failure),
            operations = results,
        })
        reportProject()
    end
end

saveButton.Activated:Connect(function()
    local proposedUrl = trim(urlBox.Text):gsub("/+$", "")
    local proposedToken = trim(tokenBox.Text)
    if not localAddressOnly(proposedUrl) then
        setStatus(status, "Use somente http://127.0.0.1:PORT ou http://localhost:PORT.", true)
        return
    end
    if #proposedToken < 24 or #proposedToken > 200 then
        setStatus(status, "Token ausente ou invalido. Copie o token do terminal do FEZYN Bridge.", true)
        return
    end
    baseUrl = proposedUrl
    bridgeToken = proposedToken
    plugin:SetSetting("FEZYN_BridgeUrl", baseUrl)
    plugin:SetSetting("FEZYN_BridgeToken", bridgeToken)
    setStatus(status, "Configuracao salva. Tentando conectar...", false)
    reportProject()
end)

scanButton.Activated:Connect(function()
    if bridgeToken == "" then
        setStatus(status, "Configure o token antes de analisar o projeto.", true)
        return
    end
    reportProject()
end)

toolbarButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)

widget:BindToClose(function()
    widget.Enabled = false
end)

plugin.Unloading:Connect(function()
    alive = false
end)

if bridgeToken ~= "" and localAddressOnly(baseUrl) then
    task.defer(reportProject)
else
    setStatus(status, "Cole o token do FEZYN Bridge e salve a conexao.", false)
end

if not polling then
    polling = true
    task.spawn(function()
        while alive do
            if bridgeToken ~= "" and localAddressOnly(baseUrl) then
                if os.clock() - lastScanAt > 12 then
                    reportProject()
                end
                local ok, response = request("GET", "/api/plugin/next")
                if ok and typeof(response) == "table" and response.job then
                    setStatus(status, "Recebendo tarefa autorizada do FEZYN...", false)
                    applyJob(response.job)
                elseif not ok then
                    setStatus(status, tostring(response), true)
                end
            end
            task.wait(2)
        end
    end)
end

print("[FEZYN] Studio Plugin " .. VERSION .. " carregado. Aguardando conexao local.");
