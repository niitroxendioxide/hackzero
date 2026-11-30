--[[
    Training map: fades the decorative `EffectPart` (Design folder) out of the world when
    the training enemies first spawn. Played through a Guide event's `OnTriggerEffect`.
]]
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Effects = require(Shared.Utility.Effects)

local FADE_TIME = 1.5

---
return function(): ()
    local Map = workspace:FindFirstChild('World') and workspace.World:FindFirstChild('Map')
    local Design = Map and Map:FindFirstChild('Design')
    local EffectPart = Design and Design:FindFirstChild('AreaEffect')

    if not EffectPart then
        return
    end

    EffectPart.Name = 'EffectPart_Fading'
    Effects:FadeOutObject(EffectPart, FADE_TIME)
end
