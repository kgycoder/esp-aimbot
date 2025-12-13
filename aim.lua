--KS SCRIPT--
--esp,aimbot
--[[
    에임봇 및 ESP (Highlight) 기능이 통합된 로컬 스크립트입니다.
    이 스크립트는 클라이언트(로컬 플레이어) 측에서만 실행됩니다.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Aimbot 설정
local FOV_RADIUS = 1000 -- 화면 중앙에서 1000픽셀 반경 내의 목표를 추적합니다. (시야각)
local is_aimbot_active = true -- 에임봇 활성화 여부 (초기값: 활성화)

-- ==============================================================================
-- 1. Aimbot Logic
-- ==============================================================================

-- 화면 중앙 좌표를 계산하는 함수
local function GetScreenCenter()
    return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
end

-- 시야각 내에서 화면 중앙에 가장 가까운 유효한 목표의 Head 위치를 찾는 함수
local function FindBestTarget()
    local bestTargetPosition = nil
    local minFovDistance = FOV_RADIUS 
    local screenCenter = GetScreenCenter()

    for _, player in Players:GetPlayers() do
        -- 1. 유효성 검사: 로컬 플레이어 제외
        if player ~= LocalPlayer then
            local character = player.Character
            
            -- 캐릭터가 존재하고, 휴머노이드가 있으며, 살아있는 상태인지 확인
            if character and character:FindFirstChildOfClass("Humanoid") and character:FindFirstChildOfClass("Humanoid").Health > 0 then
                local head = character:FindFirstChild("Head")

                -- Head 파트가 존재하고 유효한지 확인
                if head and head:IsA("BasePart") then
                    
                    -- 2. 월드 좌표를 화면 좌표로 변환
                    local headPosition = head.Position
                    local screenPos, onScreen = Camera:WorldToScreenPoint(headPosition)
                    
                    -- 3. 목표가 화면에 보이고
                    if onScreen then
                        local screenVector = Vector2.new(screenPos.X, screenPos.Y)
                        
                        -- 4. 목표의 화면 위치와 화면 중앙과의 2D 거리 계산
                        local distanceToCenter = (screenVector - screenCenter).Magnitude

                        -- 5. FOV 반경 내에 있고, 현재까지 찾은 가장 가까운 목표보다 가까울 경우
                        if distanceToCenter < FOV_RADIUS and distanceToCenter < minFovDistance then
                            minFovDistance = distanceToCenter
                            bestTargetPosition = headPosition
                        end
                    end
                end
            end
        end
    end

    return bestTargetPosition
end

-- 매 프레임마다 실행되는 에임봇 메인 루프
RunService.RenderStepped:Connect(function()
    -- 에임봇이 비활성화되어 있거나 로컬 플레이어 캐릭터가 없으면 실행하지 않습니다.
    if not is_aimbot_active or not LocalPlayer.Character then return end

    local targetPosition = FindBestTarget()

    if targetPosition then
        -- 카메라를 목표 Head 지점을 바라보도록 회전 (부드러운 에임을 원한다면 여기에 보간 로직을 추가해야 합니다)
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, targetPosition)
    end
end)


-- ==============================================================================
-- 2. ESP (Highlight) Logic
-- ==============================================================================

local function applyHighlight(character, player)
    -- 로컬 플레이어 캐릭터에는 Highlight를 적용하지 않습니다. (다른 플레이어만 강조 표시)
    if player == LocalPlayer then 
        local existingHighlight = character:FindFirstChild("EnemyESP_Highlight")
        if existingHighlight then existingHighlight:Destroy() end -- 혹시 모를 로컬 Highlight 제거
        return 
    end

    -- 이미 Highlight가 있는지 확인하여 중복 생성을 방지합니다.
    if character:FindFirstChild("EnemyESP_Highlight") then
        return
    end

    -- 새로운 Highlight 인스턴스를 생성합니다.
    local highlight = Instance.new("Highlight")
    highlight.Name = "EnemyESP_Highlight" -- 식별을 위한 이름 설정
    
    -- 윤곽선 색상 (예: 빨간색, 강조 표시)
    highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineTransparency = 0 
    
    -- 채우기 색상 투명도를 1로 설정하여 모델 내부가 채워지지 않고 윤곽선만 남도록 합니다.
    highlight.FillTransparency = 1 
    
    -- Highlight를 캐릭터 모델에 붙여 효과를 적용합니다.
    highlight.Adornee = character 
    highlight.Parent = character 
end

local function onCharacterAdded(character)
    local player = Players:GetPlayerFromCharacter(character)
    if player then
        applyHighlight(character, player)
    end
end

local function onPlayerAdded(player)
    -- 로컬 플레이어는 Highlight 대상에서 제외됩니다.
    if player == LocalPlayer then return end

    -- 캐릭터가 로드될 때 Highlight를 적용하도록 연결합니다.
    player.CharacterAdded:Connect(onCharacterAdded)

    -- 이미 캐릭터가 로드되어 있는 경우를 대비합니다.
    if player.Character then
        onCharacterAdded(player.Character)
    end
end

-- ==============================================================================
-- 3. Input & Initialization
-- ==============================================================================

-- ' 키 입력 처리 함수: 에임봇 활성화/비활성화 토글
local function HandleInput(input, gameProcessedEvent)
    -- 게임 엔진이 이미 처리한 입력(예: 채팅창 입력)은 무시합니다.
    if gameProcessedEvent then return end

    -- ' (따옴표) 키 (Enum.KeyCode.Five)가 눌렸는지 확인합니다.
    if input.KeyCode == Enum.KeyCode.Five and input.UserInputType == Enum.UserInputType.Keyboard and input.UserInputState == Enum.UserInputState.Begin then
        is_aimbot_active = not is_aimbot_active -- 활성화 상태를 토글합니다.
        -- 로컬 플레이어에게 상태를 알리는 메시지를 표시할 수 있습니다 (예: ScreenGui 사용)
        warn("Aimbot Toggled: " .. (is_aimbot_active and "ON" or "OFF")) -- 개발자 콘솔에 상태를 출력합니다.
    end
end

-- 입력 이벤트를 연결합니다.
UserInputService.InputBegan:Connect(HandleInput)

-- 플레이어 접속 이벤트를 연결합니다.
Players.PlayerAdded:Connect(onPlayerAdded)

-- 현재 접속해 있는 모든 플레이어에게 ESP를 적용합니다.
for _, player in ipairs(Players:GetPlayers()) do
    onPlayerAdded(player)
end

-- 로컬 플레이어가 리스폰될 때마다 ESP가 다른 플레이어에게 재적용되는 것을 보장합니다.
LocalPlayer.CharacterAdded:Connect(function(character)
    -- 로컬 플레이어의 캐릭터가 리스폰될 때마다 기존 플레이어들에게 Highlight를 재확인/적용합니다.
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            onCharacterAdded(player.Character)
        end
    end
end)


warn("Aimbot and ESP initialized. Press 5 to toggle Aimbot (Current: " .. (is_aimbot_active and "ON" or "OFF") .. ")")
