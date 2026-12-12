--[[
    Pain Attack 5: the Attack 1 glass orb blown up to the push radius. The outline fades to 0.99
    first (not 1, that kills the distortion), then the ball goes. Rocks get flung out with it.
]]
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Assets = ReplicatedStorage.Assets
local Shared = ReplicatedStorage.Modules.Shared
local Types = require(Shared.Types.Abilities)
local Effects = require(Shared.Utility.Effects)

-- own stream: the shared Effects RNG must not be advanced by cosmetic rolls
local Rng = Random.new()

const BALL_SIZE = 2.6 -- Orb.Ball at scale 1
const EXPAND_TIME = 0.25
const OUTLINE_TIME = 0.35
const FADE_TIME = 0.3
const ROCKS = 10

return function(Caster: Types.Caster, Radius: number)
    local Folder = Assets.Effects.Enemies.Pain.Attack1
    local Center = Caster:GetModel():GetPivot()

    local Orb = Effects:Create(Folder.Orb, EXPAND_TIME + OUTLINE_TIME + FADE_TIME + 0.1)
    local Ball = Orb.PrimaryPart :: BasePart
    local Highlight = Ball:FindFirstChildOfClass('Highlight')

    Orb:PivotTo(Center)
    Orb:ScaleTo(0.001)
    Effects:TweenModel(Orb, Radius * 2 / BALL_SIZE, EXPAND_TIME)

    task.delay(EXPAND_TIME, function()
        if Highlight then
            Effects:Tween(Highlight, {OUTLINE_TIME}, {OutlineTransparency = 0.99})
        end

        task.wait(OUTLINE_TIME)
        Effects:Tween(Ball, {FADE_TIME}, {Transparency = 1})
    end)

    -- rocks ripped off the ground and flung outward
    local Templates = Folder.Rocks:GetChildren()
    local Ground = Effects:CastMapRaycast(Center.Position, Vector3.new(0, -12, 0))
    local GroundY = if Ground then Ground.Position.Y else Center.Y - 3

    for i = 1, ROCKS do
        local Angle = (i / ROCKS) * math.pi * 2 + Rng:NextNumber(-0.3, 0.3)
        local Out = Vector3.new(math.cos(Angle), 0, math.sin(Angle))
        local From = Vector3.new(Center.X, GroundY, Center.Z) + Out * Rng:NextNumber(3, 6)
        local To = From + Out * Radius * Rng:NextNumber(0.6, 0.9) + Vector3.new(0, Rng:NextNumber(2, 5), 0)
        local Time = Rng:NextNumber(0.35, 0.5)

        local Rock = Effects:Create(Templates[Rng:NextInteger(1, #Templates)], Time + 0.1)
        Rock.Size *= Rng:NextNumber(1, 1.6)
        Rock.CFrame = CFrame.new(From)

        Effects:Tween(Rock, {Time, 'Quad', 'Out'}, {
            CFrame = CFrame.new(To) * CFrame.Angles(Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3)),
            Size = Rock.Size * 0.3,
        })
    end
end
