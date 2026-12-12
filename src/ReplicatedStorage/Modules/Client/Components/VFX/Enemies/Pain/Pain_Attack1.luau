--[[
    Pain Attack 1: a glass orb (Transparency > 1 + Occluded highlight, which makes Studio's
    glass refraction distort what is behind it) with rocks that rise off the ground, gather
    around the orb and orbit it slowly. 'Shoot' fires the orb forward; the rocks ride along.
]]
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')

local Assets = ReplicatedStorage.Assets
local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client
local Types = require(Shared.Types.Abilities)
local Effects = require(Shared.Utility.Effects)
local Characters = require(Client.Libraries.Characters)
local Enemies = require(Shared.Libraries.Enemies)

-- own stream: the shared Effects RNG must not be advanced by cosmetic rolls
local Rng = Random.new()

const ROCKS = 8
const SCALE = 1.6 -- keep ORB_SIZE in sync with the server hitbox
const ORB_OFFSET = CFrame.new(0, 1, -5)
const ORB_SIZE = vector.create(8, 8, 8)

const RISE_TIME = 0.22
const RISE_HEIGHT = 1.4
const GATHER_TIME = 0.2
const ORBIT_RADIUS = 2.1 * SCALE
const ORBIT_SPEED = 1.8 -- rad/s, slow drift around the orb
const LIFETIME = 3

type Rock = {
    Part: BasePart,
    Ground: Vector3,
    Angle: number,
    Tilt: CFrame,
    Spin: CFrame,
    Bob: number,
}

type Cast = {
    Orb: Model,
    Rocks: {Rock},
    Shot: boolean,
    Ended: boolean,
    Loop: RBXScriptConnection?,
}

local Cache: {[any]: Cast} = {}

local function Ease(t: number): number
    t = math.clamp(t, 0, 1)
    return 1 - (1 - t) ^ 3
end

local function OrbitPosition(Cast: Cast, Rock: Rock, Clock: number): Vector3
    local Angle = Rock.Angle + Clock * ORBIT_SPEED
    local Local = Vector3.new(math.cos(Angle) * ORBIT_RADIUS, math.sin(Clock * 2 + Rock.Bob) * 0.3, math.sin(Angle) * ORBIT_RADIUS)

    return (Cast.Orb:GetPivot() * Rock.Tilt):PointToWorldSpace(Local)
end

local function SetTrails(Part: Instance, State: boolean)
    for _, Trail in Part:GetDescendants() do
        if Trail:IsA('Trail') then
            Trail.Enabled = State
        end
    end
end

local function End(Caster: any, Cast: Cast)
    if Cast.Ended then
        return
    end

    Cast.Ended = true
    if Cache[Caster] == Cast then
        Cache[Caster] = nil
    end

    if Cast.Loop then
        Cast.Loop:Disconnect()
    end

    local Ball = Cast.Orb.PrimaryPart :: BasePart
    local Center = Ball.Position

    Effects:Tween(Ball, {0.2}, {Size = Vector3.zero})
    Effects:CleanUp(Cast.Orb, 0.25)

    -- scatter the rocks outward and let their trails die off
    for _, Rock in Cast.Rocks do
        local Part = Rock.Part
        local Away = (Part.Position - Center)
        Away = if Away.Magnitude > 0.01 then Away.Unit else Vector3.yAxis

        local Goal = CFrame.new(Part.Position + Away * Rng:NextNumber(4, 7) + Vector3.new(0, Rng:NextNumber(0.5, 2), 0))
            * CFrame.Angles(Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3))

        Effects:Tween(Part, {0.35, 'Quad', 'Out'}, {CFrame = Goal, Size = Part.Size * 0.2})
        task.delay(0.25, SetTrails, Part, false)
        Effects:CleanUp(Part, 0.6)
    end
end

local function Charge(Caster: any)
    -- a shot orb is already flying, leave it be
    local Old = Cache[Caster]
    if Old and not Old.Shot then
        End(Caster, Old)
    end

    local Folder = Assets.Effects.Enemies.Pain.Attack1
    local Templates = Folder.Rocks:GetChildren()
    local Start = Caster:GetModel():GetPivot() * ORB_OFFSET

    local Orb = Effects:Create(Folder.Orb, LIFETIME)
    Orb:PivotTo(Start)
    Orb:ScaleTo(0.001)
    Effects:TweenModel(Orb, SCALE, 0.2)

    local Cast: Cast = {
        Orb = Orb,
        Rocks = {},
        Shot = false,
        Ended = false,
    }

    local Ground = Effects:CastMapRaycast(Start.Position, Vector3.new(0, -12, 0))
    local GroundY = if Ground then Ground.Position.Y else Start.Position.Y - 3

    for i = 1, ROCKS do
        local Part = Effects:Create(Templates[Rng:NextInteger(1, #Templates)], LIFETIME)
        local Spread = (i / ROCKS) * math.pi * 2 + Rng:NextNumber(-0.4, 0.4)
        local Distance = Rng:NextNumber(2.5, 4.5) * SCALE
        local GroundPos = Vector3.new(Start.X + math.cos(Spread) * Distance, GroundY + Part.Size.Y * 0.4, Start.Z + math.sin(Spread) * Distance)

        Part.Size *= Rng:NextNumber(0.75, 1.15) * SCALE
        Part.CFrame = CFrame.new(GroundPos) * CFrame.Angles(Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3), Rng:NextNumber(-3, 3))

        table.insert(Cast.Rocks, {
            Part = Part,
            Ground = GroundPos,
            Angle = (i / ROCKS) * math.pi * 2,
            Tilt = CFrame.Angles(Rng:NextNumber(-0.5, 0.5), 0, Rng:NextNumber(-0.5, 0.5)),
            Spin = CFrame.Angles(Rng:NextNumber(-2, 2), Rng:NextNumber(-2, 2), Rng:NextNumber(-2, 2)),
            Bob = Rng:NextNumber(0, math.pi * 2),
        })

        task.delay(i * 0.02, SetTrails, Part, true)
    end

    local Clock = 0
    Cast.Loop = RunService.Heartbeat:Connect(function(Delta)
        if not Orb.Parent then
            End(Caster, Cast)
            return
        end

        Clock += Delta

        for _, Rock in Cast.Rocks do
            local Part = Rock.Part
            local Rotation = Part.CFrame.Rotation:Lerp(Part.CFrame.Rotation * Rock.Spin, math.min(Delta, 1))
            local Position: Vector3

            if Clock < RISE_TIME then
                -- float up off the ground
                Position = Rock.Ground + Vector3.new(0, RISE_HEIGHT * Ease(Clock / RISE_TIME), 0)
            elseif Clock < RISE_TIME + GATHER_TIME and not Cast.Shot then
                -- drift in to surround the orb
                local Risen = Rock.Ground + Vector3.new(0, RISE_HEIGHT, 0)
                Position = Risen:Lerp(OrbitPosition(Cast, Rock, Clock), Ease((Clock - RISE_TIME) / GATHER_TIME))
            else
                Position = OrbitPosition(Cast, Rock, Clock)
            end

            Part.CFrame = CFrame.new(Position) * Rotation
        end
    end)

    Cache[Caster] = Cast

    -- interrupted before shooting: let it fall apart
    task.delay(1.2, function()
        if not Cast.Shot then
            End(Caster, Cast)
        end
    end)
end

local function Shoot(Caster: any, Speed: number, Time: number, Angle: number?, Left: number?)
    -- same aim as the server hitbox, Angle fans out the burst
    local From = Caster:GetModel():GetPivot() * CFrame.Angles(0, math.rad(Angle or 0), 0) * ORB_OFFSET

    -- nothing charged (missed the charge), make one on the spot
    local Cast = Cache[Caster]
    if not Cast or Cast.Ended or Cast.Shot then
        Charge(Caster)
        Cast = Cache[Caster]
    end

    Cast.Shot = true

    -- more shots coming: charge the next orb, rocks and all, during the burst delay
    if (Left or 0) > 0 then
        Charge(Caster)
    end

    local Orb = Cast.Orb
    Orb:PivotTo(CFrame.lookAt(Orb:GetPivot().Position, Orb:GetPivot().Position + From.LookVector))

    local Params = OverlapParams.new()
    Params.FilterDescendantsInstances = Characters:GetAllHitboxes()
    Params.FilterType = Enum.RaycastFilterType.Include

    task.delay(Time, End, Caster, Cast)

    Effects:MoveProjectile(Orb, ORB_SIZE, Speed, Time, function(Target): boolean
        if not Target:CanBeHit() then
            return false
        end

        End(Caster, Cast)
        return true
    end, Params)
end

return function(Caster: Types.Caster | number, State: string, ...: any): ()
    -- the server sends shots with the enemy id
    if typeof(Caster) == 'number' then
        Caster = Enemies:GetEnemy(Caster)
        if not Caster then
            return
        end
    end

    if State == 'Charge' then
        Charge(Caster)
    elseif State == 'Shoot' then
        Shoot(Caster, ...)
    end
end
