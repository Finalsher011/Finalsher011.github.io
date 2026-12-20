--!strict
-- FEZYN ROBLOX ARCHITECT - Chat UI v0.2
-- Instale como LocalScript em StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local previous = playerGui:FindFirstChild("FEZYN_Architect")
if previous then previous:Destroy() end

local COLORS = {
    background = Color3.fromRGB(12, 15, 21),
    panel = Color3.fromRGB(19, 23, 31),
    panelLight = Color3.fromRGB(27, 33, 43),
    cyan = Color3.fromRGB(48, 205, 222),
    text = Color3.fromRGB(235, 242, 248),
    muted = Color3.fromRGB(143, 157, 171),
    userBubble = Color3.fromRGB(24, 75, 88),
    assistantBubble = Color3.fromRGB(31, 38, 49),
    error = Color3.fromRGB(255, 137, 137),
}

local function make(className: string, properties: {[string]: any}, parent: Instance): Instance
    local object = Instance.new(className)
    for key, value in properties do
        (object :: any)[key] = value
    end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {
    Name = "FEZYN_Architect",
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    DisplayOrder = 50,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui) :: ScreenGui

local panel = make("Frame", {
    Name = "Main",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.88, 0.82),
    BackgroundColor3 = COLORS.background,
    BorderSizePixel = 0,
    Visible = true,
    Active = true,
}, gui) :: Frame
make("UICorner", {CornerRadius = UDim.new(0, 16)}, panel)
make("UIStroke", {Color = Color3.fromRGB(53, 72, 87), Transparency = 0.2, Thickness = 1.2}, panel)
make("UISizeConstraint", {
    MinSize = Vector2.new(310, 390),
    MaxSize = Vector2.new(590, 700),
}, panel)
local panelScale = make("UIScale", {Scale = 0.96}, panel) :: UIScale

local header = make("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 68),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, panel) :: Frame
make("UICorner", {CornerRadius = UDim.new(0, 16)}, header)
make("Frame", {
    Name = "HeaderMask",
    Position = UDim2.new(0, 0, 1, -16),
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundColor3 = COLORS.panel,
    BorderSizePixel = 0,
}, header)

make("TextLabel", {
    Position = UDim2.new(0, 20, 0, 12),
    Size = UDim2.new(1, -100, 0, 24),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = "FEZYN  /  ROBLOX ARCHITECT",
    TextColor3 = COLORS.text,
    TextSize = 15,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local subtitle = make("TextLabel", {
    Position = UDim2.new(0, 20, 0, 38),
    Size = UDim2.new(1, -100, 0, 17),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "CHAT CONSTRUTOR  •  CONECTANDO...",
    TextColor3 = COLORS.cyan,
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header) :: TextLabel

local closeButton = make("TextButton", {
    Name = "Close",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -14, 0, 15),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = COLORS.panelLight,
    Text = "×",
    TextColor3 = COLORS.text,
    Font = Enum.Font.GothamMedium,
    TextSize = 22,
    AutoButtonColor = true,
}, header) :: TextButton
make("UICorner", {CornerRadius = UDim.new(0, 9)}, closeButton)

make("TextLabel", {
    Position = UDim2.new(0, 18, 0, 78),
    Size = UDim2.new(1, -36, 0, 34),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Descreva o que deseja criar. O servidor valida e constrói no seu jogo.",
    TextColor3 = COLORS.muted,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, panel)

local messages = make("ScrollingFrame", {
    Name = "Messages",
    Position = UDim2.new(0, 14, 0, 120),
    Size = UDim2.new(1, -28, 1, -190),
    BackgroundColor3 = Color3.fromRGB(15, 19, 26),
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = COLORS.cyan,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
}, panel) :: ScrollingFrame
make("UICorner", {CornerRadius = UDim.new(0, 12)}, messages)
make("UIPadding", {
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 10),
    PaddingRight = UDim.new(0, 10),
}, messages)
make("UIListLayout", {
    Padding = UDim.new(0, 9),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, messages)

local composer = make("Frame", {
    Name = "Composer",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 14, 1, -14),
    Size = UDim2.new(1, -28, 0, 52),
    BackgroundColor3 = COLORS.panelLight,
    BorderSizePixel = 0,
}, panel) :: Frame
make("UICorner", {CornerRadius = UDim.new(0, 12)}, composer)
make("UIStroke", {Color = Color3.fromRGB(56, 75, 89), Transparency = 0.35, Thickness = 1}, composer)

local input = make("TextBox", {
    Name = "Prompt",
    Position = UDim2.new(0, 13, 0, 0),
    Size = UDim2.new(1, -72, 1, 0),
    BackgroundTransparency = 1,
    ClearTextOnFocus = false,
    Font = Enum.Font.Gotham,
    PlaceholderText = "Ex.: crie um NPC R15 chamado Guarda",
    PlaceholderColor3 = COLORS.muted,
    Text = "",
    TextColor3 = COLORS.text,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, composer) :: TextBox

local sendButton = make("TextButton", {
    Name = "Send",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -7, 0.5, 0),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = COLORS.cyan,
    Text = "↑",
    TextColor3 = Color3.fromRGB(8, 18, 22),
    Font = Enum.Font.GothamBold,
    TextSize = 22,
    AutoButtonColor = true,
}, composer) :: TextButton
make("UICorner", {CornerRadius = UDim.new(0, 10)}, sendButton)

local toggle = make("TextButton", {
    Name = "OpenFEZYN",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -20, 1, -22),
    Size = UDim2.fromOffset(54, 54),
    BackgroundColor3 = COLORS.panel,
    Text = "F",
    TextColor3 = COLORS.cyan,
    Font = Enum.Font.GothamBlack,
    TextSize = 25,
    Visible = false,
    AutoButtonColor = true,
}, gui) :: TextButton
make("UICorner", {CornerRadius = UDim.new(1, 0)}, toggle)
make("UIStroke", {Color = COLORS.cyan, Thickness = 1.5, Transparency = 0.15}, toggle)

local layoutOrder = 0
local function addMessage(message: string, fromUser: boolean, isError: boolean?)
    layoutOrder += 1
    local row = make("Frame", {
        Name = "MessageRow",
        Size = UDim2.new(1, -2, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = layoutOrder,
    }, messages) :: Frame

    local side = if fromUser then 1 else 0
    local bubble = make("Frame", {
        Name = "Bubble",
        AnchorPoint = Vector2.new(side, 0),
        Position = UDim2.new(side, 0, 0, 0),
        Size = UDim2.new(0.86, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = if fromUser then COLORS.userBubble else COLORS.assistantBubble,
        BorderSizePixel = 0,
    }, row) :: Frame
    make("UICorner", {CornerRadius = UDim.new(0, 10)}, bubble)
    make("UIPadding", {
        PaddingTop = UDim.new(0, 9),
        PaddingBottom = UDim.new(0, 9),
        PaddingLeft = UDim.new(0, 11),
        PaddingRight = UDim.new(0, 11),
    }, bubble)

    make("TextLabel", {
        Name = "Text",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = message,
        TextColor3 = if isError then COLORS.error else COLORS.text,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, bubble)

    task.defer(function()
        messages.CanvasPosition = Vector2.new(0, math.max(0, messages.AbsoluteCanvasSize.Y))
    end)
end

local remotes = ReplicatedStorage:WaitForChild("FEZYN_Remotes", 12)
local requestEvent: RemoteEvent? = nil
local responseEvent: RemoteEvent? = nil

if remotes and remotes:IsA("Folder") then
    local requestFound = remotes:WaitForChild("BuildRequest", 8)
    local responseFound = remotes:WaitForChild("BuildResponse", 8)
    if requestFound and requestFound:IsA("RemoteEvent") then requestEvent = requestFound end
    if responseFound and responseFound:IsA("RemoteEvent") then responseEvent = responseFound end
end

local nextRequestId = 0
if responseEvent then
    responseEvent.OnClientEvent:Connect(function(_requestId: number, succeeded: boolean, message: string)
        addMessage(message, false, not succeeded)
    end)
end

local function sendPrompt()
    local prompt = string.gsub(input.Text, "^%s*(.-)%s*$", "%1")
    if prompt == "" then return end
    if #prompt > 240 then
        addMessage("Seu pedido passou de 240 caracteres. Resuma um pouco.", false, true)
        return
    end

    addMessage(prompt, true, false)
    input.Text = ""

    if not requestEvent then
        addMessage("Não encontrei a conexão com o servidor FEZYN. Confira se o Script está em ServerScriptService.", false, true)
        return
    end

    nextRequestId += 1
    requestEvent:FireServer(nextRequestId, prompt)
end

sendButton.Activated:Connect(sendPrompt)
input.FocusLost:Connect(function(enterPressed)
    if enterPressed then sendPrompt() end
end)

closeButton.Activated:Connect(function()
    local tween = TweenService:Create(panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.94})
    tween:Play()
    tween.Completed:Once(function()
        panel.Visible = false
        toggle.Visible = true
    end)
end)

toggle.Activated:Connect(function()
    toggle.Visible = false
    panel.Visible = true
    panelScale.Scale = 0.94
    TweenService:Create(panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
end)

TweenService:Create(panelScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

if requestEvent and responseEvent then
    subtitle.Text = "CHAT CONSTRUTOR  •  CONECTADO"
    addMessage("FEZYN Architect conectado. Escreva o que deseja construir no seu jogo.", false, false)
else
    subtitle.Text = "AGUARDANDO CONEXÃO DO SERVIDOR"
    subtitle.TextColor3 = COLORS.error
    addMessage("A interface abriu, mas o servidor não foi encontrado. Instale o Script FEZYN em ServerScriptService.", false, true)
end

addMessage("Exemplos: 'crie um NPC R15 chamado Guarda', 'crie um NPC R6 chamado Soldado', 'construa uma plataforma', 'crie uma parede' ou digite 'ajuda'.", false, false)