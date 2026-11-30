--!strict
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService('TweenService')

--
local EffectUtil = {
	General = nil :: Folder?,
}

if RunService:IsClient() then
	EffectUtil.General = (ReplicatedStorage :: any).Assets:WaitForChild("Effects"):WaitForChild("General")
end

local Client = ReplicatedStorage.Modules.Client
local Shared = ReplicatedStorage.Modules.Shared

local Random_Number = Random.new()

local Debugger = require(ReplicatedStorage.Modules.Shared.Utility.Debugger)
local Mock = require(Shared.Utility.Mock)
local World = require(script.Parent.Parent.World)
local GameEnum = require(Shared.GameEnum)
local Enemies = require(Shared.Libraries.Enemies)

local Settings: any;
local Characters;
local CameraShaker;
local LightningBolt;
if RunService:IsClient() then
	Settings = require(Client.Packages.Settings)
	Characters = require(Client.Libraries.Characters) :: any
	CameraShaker = require(Client.Utility.Libraries.CameraShaker)
	LightningBolt = require(Client.Utility.Libraries.LightningBolt)
end

local Effects_Folder = workspace:WaitForChild('World'):WaitForChild('Effects')
local Assets = (ReplicatedStorage :: any).Assets.Effects


export type TweenGoals = {
	Size: (Vector3 | UDim2 | vector)?,
	CFrame: CFrame?,
	Position: (Vector3 | UDim2 | vector)?,
	Orientation: Vector3?,
	Transparency: number?,
	Brightness: number?,
	Range: number?,
	[string]: any?,
}

function EffectUtil:Tween(Object: Instance, Info: {number | string | boolean | nil}, Goals: TweenGoals): Tween?
	--
	if (Object == nil) then
		return nil
	end

	local Time, Ease, Direction = Info[1] :: number, (Info[2] or 'Linear') :: string, (Info[3] or 'Out') :: string;
	local Reverse, Delay = Info[5] or false, Info[6] or 0
	local NewInfo = typeof(Info) == 'TweenInfo' and Info or TweenInfo.new(
		Time,
		(Enum.EasingStyle :: any)[Ease] :: Enum.EasingStyle,
		(Enum.EasingDirection :: any)[Direction] :: Enum.EasingDirection,
		(Info[4] :: number) or 0,
		Reverse :: boolean,
		(Delay :: number)
	)

	--
	local Tween = TweenService:Create(Object, NewInfo, Goals)
	Tween:Play()

	Tween.Completed:Once(function()
		Tween:Destroy()
	end)

	return Tween
end

function EffectUtil:CustomTween(Object: Instance, Info: { number | string | boolean }, Goals: TweenGoals): (thread?)
	local function DoTween()
		local StartTime = os.clock();
		local StartValues = {};

		for Key in Goals do
			StartValues[Key] = (Object :: any)[Key]
		end

		while os.clock() - StartTime < (Info[1] :: number) do
			local ProgressValue = math.min((os.clock() - StartTime) / Info[1] :: number, 1)
			local Alpha = TweenService:GetValue(ProgressValue, (Enum.EasingStyle :: any)[Info[2] or 'Quad'], (Enum.EasingDirection :: any)[Info[3] or 'Out'])
			
			for Property, GoalValue in Goals do
				local OriginalValue = StartValues[Property];

				(Object :: any)[Property] = OriginalValue + (GoalValue - OriginalValue) * Alpha
			end

			task.wait()
		end
	end

	if Info[4] then
		DoTween()

		return nil;
	end

	return task.spawn(DoTween)
end

--[[
	@param Object Beam (the beam to fade out)
	@param number Info[1] = Time
	@param string Info[2] = Easing Style
	@param string Info[3] = Easing Direction
	@param bool Info[4] = Whether to defer or not the thread for fading out the beams.
]]
function EffectUtil:FadeOutBeams(Object: Beam, Info: { number | string | boolean }): (thread?)
	local function DoTween()
		local StartTime = os.clock();
		local StartValues = {};

		for _, Keypoint in Object.Transparency.Keypoints do
			table.insert(StartValues, {
				Keypoint.Time,
				Keypoint.Value,
				Keypoint.Envelope,
			})
		end

		while os.clock() - StartTime < (Info[1] :: number) do
			local ProgressValue = math.min((os.clock() - StartTime) / Info[1] :: number, 1)
			local Alpha = TweenService:GetValue(ProgressValue, (Enum.EasingStyle :: any)[Info[2] or 'Quad'], (Enum.EasingDirection :: any)[Info[3] or 'Out'])

			local Keypoints = {}
			for _, KeypointValue in StartValues do
				local Time = KeypointValue[1]
				local Value = KeypointValue[2] + (1 - KeypointValue[2]) * Alpha
				local Envelope = KeypointValue[3]
				table.insert(Keypoints, NumberSequenceKeypoint.new(Time, Value, Envelope))
			end

			Object.Transparency = NumberSequence.new(Keypoints)

			task.wait()
		end
	end

	if Info[4] then

		return nil;
	end

	return task.spawn(DoTween)
end


--[[
	Fades a cosmetic object (and everything under it) out of the world, then destroys it.
	Particles and trails stop emitting, beams fade through their transparency sequence,
	parts / decals / lights are tweened out.
	@param Object Instance the root to fade (a part, model or folder)
	@param Time number how long the fade takes, defaults to 1
	@param KeepObject boolean? leave the faded instances in place instead of destroying them
]]
function EffectUtil:FadeOutObject(Object: Instance, Time: number?, KeepObject: boolean?)
	local Duration = Time or 1
	local Targets = Object:GetDescendants()
	table.insert(Targets, Object)

	local LongestLifetime = 0

	for _, Target in Targets do
		if Target:IsA("ParticleEmitter") then
			Target.Enabled = false
			LongestLifetime = math.max(LongestLifetime, Target.Lifetime.Max)
		elseif Target:IsA("Trail") then
			Target.Enabled = false
			LongestLifetime = math.max(LongestLifetime, Target.Lifetime)
		elseif Target:IsA("Beam") then
			EffectUtil:FadeOutBeams(Target, { Duration, 'Quad' })
		elseif Target:IsA("BasePart") or Target:IsA("Decal") then -- Decal covers Texture
			EffectUtil:Tween(Target, { Duration, 'Quad' }, { Transparency = 1 })
		elseif Target:IsA("Light") then
			EffectUtil:Tween(Target, { Duration, 'Quad' }, { Brightness = 0 })
		elseif Target:IsA("Highlight") then
			EffectUtil:Tween(Target, { Duration, 'Quad' }, { FillTransparency = 1, OutlineTransparency = 1 })
		end
	end

	if not KeepObject then
		EffectUtil:CleanUp(Object, math.max(Duration, LongestLifetime))
	end
end

function EffectUtil:FromGui<T>(name: string): T & GuiObject
	local PlayerGui = Players.LocalPlayer.PlayerGui

	return ((PlayerGui:FindFirstChild("Effects") :: GuiObject):FindFirstChild(name)) :: GuiObject & T
end


function EffectUtil:RecolorToGroundColor(At: Vector3, Particles: { ParticleEmitter }, MaxRange: number)
	local MapParams = World:GetMapParams() :: RaycastParams
	local Cast = EffectUtil:CastMapRaycast(At, vector.create(0, -(MaxRange or 1000)), MapParams)

	if Cast then
		local Seq = ColorSequence.new(Cast.Color)
		for _, Particle in Particles do
			Particle.Color = Seq
		end
	elseif not Cast then
		for _, Particle in Particles do
			Particle.Enabled = false
		end
	end

end

function EffectUtil:CleanUp(Object: any, Time: number)
	return task.delay((Time or 0) / World:GetSpeed(), function()
		local typeOf = typeof(Object)

		if typeOf == 'Instance' or (typeOf == 'table' and Object.Destroy) then
			Object:Destroy()
		elseif typeOf == 'RBXScriptConnection' then
			Object:Disconnect()
		elseif typeOf == 'function' then
			Object()
		elseif typeOf == 'thread' and (coroutine.running() ~= Object) then
			task.cancel(Object)
		end
	end)
end

function EffectUtil:HueShift(Obj: BasePart, Shift: number, Filter: ((a: ParticleEmitter) -> (number))?)
	for _, Particle: Instance in Obj:GetDescendants() do
		if not Particle:IsA("ParticleEmitter") then
			continue
		end

		local HueShiftVal = Filter and Filter(Particle) or Shift
		if HueShiftVal == 0 then
			continue
		end

		local Points = {}
		for _, Keypoint in Particle.Color.Keypoints do
			local Hue, S, V	= Keypoint.Value:ToHSV()
			local New = Hue + (HueShiftVal / 360)

			if New > 1 then
				New -= 1
			elseif New < 0 then
				New += 1
			end
			local Color = Color3.fromHSV(New, S, V)

			table.insert(Points, ColorSequenceKeypoint.new(Keypoint.Time, Color))
		end

		Particle.Color = ColorSequence.new(Points)
		table.clear(Points)
	end
end

function EffectUtil:MultiClean(Objects: {any}, Time: number)
	for _, newObj in Objects do
		EffectUtil:CleanUp(newObj, Time)
	end
end

export type LightningBoltCreationData = {
	CasterModel: Model,
	Ground: (RaycastResult<BasePart> & { Color: Color3 })?,
	A1Parent: Instance?,
	A0Parent: Instance?,
	A1Instance: Instance?,
	A0Instance: Instance?,
	LightningColor: Color3?,
	SubpartColor: Color3?,
	A1WorldPos: vector?,
	A0WorldPos: vector?,
	BoltCount: (number | NumberRange)?,
	CurveSize: number?,
	Parent: Instance?,
	Radius: NumberRange?,
}

function EffectUtil:CreateLightningBolt(Data: LightningBoltCreationData)
	if (typeof(Data.CasterModel) ~= 'Instance' or not Data.CasterModel:IsA('Model'))
	and (Data.A1Instance == nil and Data.A0Instance == nil and Data.Parent == nil)
	then
		Debugger:DebugLine("EffectUtil.CreateLightningBolt", "CasterModel is not a valid Model", 2)

		return
	end

	local Ground = Data.Ground;
    local Color = Data.LightningColor or Color3.fromRGB(112, 150, 255);
    local Parent = Data.Parent or EffectUtil:GetParent()
    
    local A1 = Data.A1Instance;
	if A1 == nil then
		A1 = Instance.new('Attachment')
		A1.Name = 'LightningBoltAttachment'
		A1.Position = (vector.create :: any)(EffectUtil:Random(-0.5, 0.5), EffectUtil:Random(-1, 1), EffectUtil:Random(-0.5, 0.5))
		A1.WorldAxis = EffectUtil:RandomV3()
		A1.Parent = Data.CasterModel.PrimaryPart
	end
    
	A1 = (A1 :: Attachment)

    local Attachment = Data.A0Instance;
	if Attachment == nil then
		Attachment = Instance.new('Attachment')
		Attachment.WorldPosition = A1.WorldPosition
		Attachment.WorldAxis = EffectUtil:RandomV3()
		Attachment.Parent = workspace.Terrain
	end

	Attachment = (Attachment :: Attachment)

	if Data.A0WorldPos then
		Attachment.WorldPosition = Data.A0WorldPos :: any
	end

	if Data.A1WorldPos then
		A1.WorldPosition = Data.A1WorldPos :: any
	end

    if Data.Ground ~= nil then
		Ground = Ground :: (RaycastResult & { Color: Color3 })
		if Data.A0WorldPos ~= nil then
			EffectUtil:Tween(Attachment :: Attachment, {.1}, {WorldPosition = Ground.Position})
		end

		local Floor = EffectUtil:Create((EffectUtil.General :: any).FloorPart :: any, 1.25)
		Floor:PivotTo(CFrame.lookAlong(Ground.Position, Ground.Normal) * CFrame.Angles(-math.pi/2, 0, 0))
		Floor.Parent = Parent

		for _, v in Floor:GetDescendants() or {} do
			if v:HasTag('Recolorable') then
				v.Color = ColorSequence.new(Data.SubpartColor or Color)
			end
		end

		EffectUtil:RecolorSmoke(Ground, Floor:GetDescendants())

		task.delay(.1, function()
			EffectUtil:Emit(Floor, true)
		end)

		EffectUtil:CleanUp(Floor, 2.5)
    end
    
    local CurveSize = Data.CurveSize or 5.5
    local Radius = typeof(NumberRange) == 'NumberRange' and {NumberRange.Min, NumberRange.Max} or {0.9, 2.25}
    local RandomCurve = EffectUtil:Random(-CurveSize, CurveSize)
	local BoltSegCount = if Data.BoltCount == nil then EffectUtil:Random(8, 14) else 
		typeof(Data.BoltCount) == 'number' and Data.BoltCount or EffectUtil:Random(Data.BoltCount.Min, Data.BoltCount.Max)

    local NewBolt = (LightningBolt :: any).new(A1, Attachment, BoltSegCount)
    NewBolt.CurveSize0, NewBolt.CurveSize1 = RandomCurve, -RandomCurve
    NewBolt.PulseSpeed = EffectUtil:Random(9, 24)
    NewBolt.PulseLength = EffectUtil:Random(.75, 4)
    NewBolt.ContractFrom = 0
    NewBolt.MinRadius, NewBolt.MaxRadius = Radius[1], Radius[2]
    NewBolt.Thickness = EffectUtil:Random(.15, .3)
    NewBolt.Frequency = EffectUtil:Random(.2, .5)
    NewBolt.Color = Color
    NewBolt.Parent = Parent
    
    EffectUtil:CleanUp(Attachment, 5)
    EffectUtil:CleanUp(A1, 5)
end

function EffectUtil:CastMapRaycast(from: Vector3 | vector | CFrame, dir: vector | Vector3, Params: RaycastParams?): RaycastResult & {Color: Color3}
	if not Params then
		Params = RaycastParams.new()
		Params.FilterType = Enum.RaycastFilterType.Include
		Params.FilterDescendantsInstances = {(workspace :: any).World.Map}
	end

	from = (if typeof(from) == 'CFrame' then from.Position else from) :: Vector3

	local Result = workspace:Raycast(from, dir :: any, Params);
	if Result then
		Result = {
			Instance = Result.Instance,
			Color = if Result.Instance:GetAttribute('GroundColor') then Result.Instance:GetAttribute('GroundColor') else Result.Instance.Color,
			Material = Result.Material,
			Position = Result.Position,
			Distance = Result.Distance,
			Normal = Result.Normal,
		}
	end

	return Result :: any
end

function EffectUtil:SetRandomSeed(n: number)
	Random_Number = Random.new(n)
end

function EffectUtil:Random(min: number, max: number): (number)
	return Random_Number:NextNumber(min, max)
end

function EffectUtil:RandomInt(min: number, max: number): (number)
	return Random_Number:NextInteger(min, max)
end

function EffectUtil:RandomV3(MaxExtraMagnitude: number?): Vector3
	return Random_Number:NextUnitVector() * EffectUtil:Random(0.999999, 1 + (MaxExtraMagnitude or 0))
end

function EffectUtil:RandomAngles()
	return CFrame.Angles(
		Random_Number:NextNumber(-math.pi, math.pi), 
		Random_Number:NextNumber(-math.pi, math.pi), 
		Random_Number:NextNumber(-math.pi, math.pi)
	)
end

--[[
	Returns the waited time divided by world speed, so it's useful for effects
]]
function EffectUtil:Wait(time_to_wait: number?)
	return task.wait(time_to_wait) / World:GetSpeed()
end

function EffectUtil:Create<T>(Asset: T & Instance, Time: number?, Parent: (Instance | boolean)?): (T, thread)
	local Dir = string.split(debug.info(2, 's'), '.')
	local Name = Dir[#Dir]

	if not Effects_Folder:FindFirstChild(Name) then
		local New_Folder = Instance.new('Folder')
		New_Folder.Name = Name
		New_Folder.Parent = Effects_Folder
	end

	local Cloned = (Asset :: Instance):Clone()
	if Parent ~= false then
		Cloned.Parent = (typeof(Parent) ~= 'nil' and typeof(Parent) ~= 'boolean') and Parent or Effects_Folder:FindFirstChild(Name)
	end

	local DeleteThread = EffectUtil:CleanUp(Cloned, Time or 100000)

	return Cloned :: T, DeleteThread
end

function EffectUtil:ImpactFrame(Time: number, Contrast: number?, Saturation: number?, Brightness: number?, TintColor3: Color3?)
	Time = Time or 1 / 12
	
	local ImpactFramesEnabled = Settings:Get('ImpactFrames', 'Graphics')
	print(ImpactFramesEnabled)
	if not ImpactFramesEnabled then
		local h_cc = Instance.new("ColorCorrectionEffect")
		EffectUtil:CleanUp(h_cc, Time)
		return h_cc
	end

	local newCorrection = Instance.new("ColorCorrectionEffect")
    newCorrection.Saturation = Saturation or -1.3
    newCorrection.Contrast = Contrast or -2
    newCorrection.Brightness = Brightness or 0
    newCorrection.Parent = Lighting

	EffectUtil:CleanUp(newCorrection, Time)

	return newCorrection
end

local FACES = {
	[Enum.NormalId.Front] = Enum.NormalId.Back,
	[Enum.NormalId.Back] = Enum.NormalId.Front,
	[Enum.NormalId.Left] = Enum.NormalId.Right,
	[Enum.NormalId.Right] = Enum.NormalId.Left,
	[Enum.NormalId.Bottom] = Enum.NormalId.Top,
	[Enum.NormalId.Top] = Enum.NormalId.Bottom,
}

function EffectUtil:ReverseEmitter(Particle: ParticleEmitter)
	local Face = FACES[Particle.EmissionDirection]
	if not Face then
		return
	end

	Particle.EmissionDirection = Face
end

function EffectUtil:TweenModel(Model: Model, ScaleGoal: number, Time: number, Style: string?, Direction: string?)
	ScaleGoal = math.max(ScaleGoal, 0.001)

	task.spawn(function()
		local StartScale = Model:GetScale()
		local ActiveTime = 0;
		local EaseStyle = (Enum.EasingStyle :: any)[Style or 'Quad']
		local EaseDirection = (Enum.EasingDirection :: any)[Direction or 'Out']

		while ActiveTime <= Time do
			ActiveTime += EffectUtil:Wait() :: number

			local TotalTime = ActiveTime / Time;
			local Alpha = TweenService:GetValue(TotalTime, EaseStyle, EaseDirection)

			Model:ScaleTo(StartScale + (ScaleGoal - StartScale) * Alpha)
		end
	end)

end

function EmitObj(Objects: ParticleEmitter)
	local GraphicSettings = math.max(UserSettings().GameSettings.SavedQualityLevel.Value / 10, 0.3)
	local CorrectedAmount = math.ceil((Objects:GetAttribute('EmitCount') :: number or 0) * GraphicSettings)

	Objects:Emit(CorrectedAmount)
end

function EffectUtil:Emit(Asset: Instance, Light: boolean?): ()
	local WorldSpeed = World:GetSpeed() :: number
	if Asset:IsA('ParticleEmitter') then
		local Delay = Asset:GetAttribute('EmitDelay') or 0
		task.delay( Delay :: number / WorldSpeed, EmitObj, Asset)

		return;
	end

	for _, Objects in Asset:GetDescendants() do
		if Objects:IsA('ParticleEmitter') then

			local Delay = Objects:GetAttribute('EmitDelay') or 0
			task.delay( Delay :: number / WorldSpeed, EmitObj, Objects)
		elseif Objects:IsA('PointLight') and (Light == true) then
			EffectUtil:Tween(Objects, {.5 / WorldSpeed}, {Brightness = 0})
		end
	end
end

function EffectUtil.TableShortcut(tab: {})
	return tab
end

function EffectUtil:CreateRocks(RaycastResult: RaycastResult, Size: Vector3 | vector, Count: number | {number}, Range: number, Rotation: {number}, Parent: Instance?, Time: number?)
	local RocksToCreate = (typeof(Count) == 'table' and Random_Number:NextInteger(Count[1], Count[2]) or Count) :: number
	local Center = RaycastResult.Position
	local Base = RaycastResult.Instance
	local Normal = RaycastResult.Normal

	local hasColor = pcall(function(...)
		return (RaycastResult :: any).Color;
	end)

	local RangeError = (360 / RocksToCreate)
	local RockItems = Assets.General.Rocks:GetChildren()
	RaycastResult = (RaycastResult :: RaycastResult & { Color: Color3 })

	for i = 1, RocksToCreate do
		local Angle = math.rad((360 / RocksToCreate) * i  + Random_Number:NextNumber(-RangeError/1.5, RangeError/1.5));
		local Distance = typeof(Range) == 'table' and Random_Number:NextNumber((Range :: { number })[1], (Range :: { number })[2]) or Range;
		local BasePosition = Center + Vector3.new(math.cos(Angle) * Distance, 0, math.sin(Angle) * Distance)
		local XRot = math.rad(Random_Number:NextNumber(Rotation[1], Rotation[2]))
		
		local RockCreated = RockItems[math.random(1, #RockItems)]:Clone() --Instance.new("Part")
		local RockSize = (Size :: any) * vector.create(Random_Number:NextNumber(0.8, 1.2), Random_Number:NextNumber(0.8, 1.2), Random_Number:NextNumber(0.8, 1.2))
		RockCreated.Size = RockSize * 0.75;


		local RockBaseCFrame = CFrame.lookAt(BasePosition, Center) * CFrame.new(0, RockCreated.Size.Y/2, Distance)
		local RockGoalCFrame = (CFrame.lookAt(BasePosition, Center) * CFrame.new(0, RockCreated.Size.Y/2, 0)) * CFrame.Angles(XRot * 0.5, 0, 0)
		RockCreated.CFrame =  RockBaseCFrame;
		RockCreated.CanCollide = false;
		RockCreated.Anchored = true;
		RockCreated.Material = RaycastResult.Material;
		RockCreated.Color = hasColor and RaycastResult.Color or Base.Color;
		RockCreated.Parent = Parent or (workspace :: any).World.Effects

		EffectUtil:Tween(RockCreated, { Random_Number:NextNumber(0.15, 0.25), 'Back' }, { Size = RockSize })
		EffectUtil:Tween(RockCreated, { 0.2, 'Quint' }, {CFrame = RockGoalCFrame * CFrame.Angles(0, Random_Number:NextNumber(-math.pi * 0.25, math.pi * 0.25), 0)})

		task.delay(Time or 2.5, function()
			EffectUtil:Tween(RockCreated, { 0.7, 'Cubic', 'InOut' }, {Position = RockCreated.Position - Normal * 2.5})
			EffectUtil:Tween(RockCreated, { 0.5, 'Cubic', 'InOut' }, {Size = Vector3.zero})

			EffectUtil:CleanUp(RockCreated, 1.5)
		end)
	end
end

function EffectUtil:RecolorSmoke(RaycastResult: RaycastResult, Particles: {Instance | ParticleEmitter})
	if RaycastResult == nil then
		return;
	end
	
	local HasColor = pcall(function(...)
		return (RaycastResult :: any).Color == nil;
	end)

	for _, Particle: ParticleEmitter in Particles do
		if Particle:HasTag('Smoke') then
			local UsedColor = (HasColor and (RaycastResult :: RaycastResult & { Color: Color3 }).Color or RaycastResult.Instance.Color) :: Color3
			Particle.Color = ColorSequence.new(UsedColor)
		end
	end
end

function EffectUtil:ShootRocks(RaycastResult: RaycastResult, Amount: number | {number}, Speed: number | {number}, Parent: Instance?)
	local RocksToCreate = (typeof(Amount) == 'table' and Random_Number:NextInteger(Amount[1], Amount[2]) or Amount) :: number
	local Center = RaycastResult.Position
	local Base = RaycastResult.Instance
	local Normal = RaycastResult.Normal

	local RangeError = (360 / RocksToCreate)
	RaycastResult = (RaycastResult :: RaycastResult & {Color: Color3})

	local hasColor = pcall(function(...)
		return (RaycastResult :: any).Color;
	end)

	for i = 1, RocksToCreate do
		local SpeedRange = (typeof(Speed) == 'table' and Random_Number:NextNumber(Speed[1], Speed[2]) or Speed) :: number
		local Angle = math.rad((360 / RocksToCreate) * i  + Random_Number:NextNumber(-RangeError/1.5, RangeError/1.5));
		
		local RockCreated = Instance.new("Part")
		local RockSize = vector.one * Random_Number:NextNumber(0.8, 1.2)
		RockCreated.Size = (RockSize * 0.75) :: any;
		RockCreated.CFrame = CFrame.lookAlong(Center, Normal);
		RockCreated.CanCollide = true;
		RockCreated.Material = Base.Material;
		RockCreated.Color = hasColor and RaycastResult.Color or Base.Color;
		RockCreated.Parent = Parent or (workspace :: any).World.Effects;

		local Bv = Instance.new("BodyVelocity")
		Bv.Velocity = (CFrame.new(Center) * CFrame.Angles(math.rad(45), Angle, 0)).LookVector * SpeedRange
		Bv.MaxForce = (vector.one * math.huge) :: any;
		Bv.Parent = RockCreated

		local Bang = Instance.new("BodyAngularVelocity")
		Bang.AngularVelocity = Random_Number:NextUnitVector() * (SpeedRange * Random_Number:NextNumber(0.8, 1.2))
		Bang.MaxTorque = (vector.one * math.huge) :: any;
		Bang.Parent = RockCreated

		EffectUtil:CleanUp(Bv, 0.15);
		EffectUtil:CleanUp(Bang, 0.15);
		task.delay(1.25, function()
			EffectUtil:Tween(RockCreated, { 0.5, 'Quad' }, {Size = vector.zero})
		end)
	end
end

function EffectUtil:Weld(Object: BasePart, Welded: BasePart)
	local Weld = Instance.new('WeldConstraint')
	Weld.Part0 = Object
	Weld.Part1 = Welded
	Weld.Parent = Object

	return Weld
end

function EffectUtil:FollowWithAlignments(Object: BasePart, ParentToWeld: BasePart, Force: number, NoRotation: boolean)
	local Att0 = Instance.new('Attachment')
	Att0.Parent = Object

	local Att1 = Instance.new('Attachment')
	Att1.Parent = ParentToWeld

	---
	if not NoRotation then
		local AlignOrientation = Instance.new('AlignOrientation')
		AlignOrientation.Responsiveness = 25
		AlignOrientation.Attachment0 = Att0
		AlignOrientation.Attachment1 = Att1
		AlignOrientation.MaxTorque = Force
		AlignOrientation.MaxAngularVelocity = 45
		AlignOrientation.Parent = Att0
	end

	local AlignPosition = Instance.new('AlignPosition')
	AlignPosition.Responsiveness = 32
	AlignPosition.Attachment0 = Att0
	AlignPosition.Attachment1 = Att1
	AlignPosition.MaxForce = Force
	AlignPosition.MaxVelocity = 60
	AlignPosition.Parent = Att0

	return Att0, Att1
end


function EffectUtil:GetParent(Name: string?): Instance
	local WorldFolder = workspace:FindFirstChild("World") :: any

	if Name then
		return WorldFolder.Effects:FindFirstChild(Name) or WorldFolder.Effects;
	end

	return WorldFolder.Effects
end

function EffectUtil:Toggle(Object: Instance, State: boolean, Filter: ((Object: ParticleEmitter | Beam | Instance) -> (boolean))?, IncludeLights: boolean?)
	if Object:IsA('ParticleEmitter') then
		Object.Enabled = State

		return
	end
	
	for _, Child in Object:GetDescendants() do
		if not (Child:IsA('ParticleEmitter') or Child:IsA('Beam') or (IncludeLights and Child:IsA("PointLight"))) then
			continue
		end

		if (Filter and Filter(Object)) or Filter == nil then
			Child.Enabled = State
		end
	end
end

type Lerpable = vector | Vector3 | Vector2 | number
function EffectUtil:Quad<T>(p0: T & Lerpable, p1: T & Lerpable, p2: T & Lerpable, t: number): T & Lerpable
	return (1 - t)^2 * p0 + 2 * (1 - t) * t * p1 + t^2 * p2
end


export type CamShakePreset = "Bump" 
| "Hit" 
| "Explosion" 
| "BlowUp" 
| "SoftHit" 
| "BarrageHit" 
| "HeavilyHurt" 
| "WindBreak" 
| "Surprise" 
| "Shoot" 
| "Earthquake"
| "Terrified"

function EffectUtil:ShakeCamera(Preset: CamShakePreset)
	local IsCameraShakeEnabled = Settings:Get("CameraShake", "Graphics");
	if not IsCameraShakeEnabled then
		return Mock;
	end


	local Camera = workspace.CurrentCamera
	local NewCamShake = (CameraShaker :: any).new(Enum.RenderPriority.Last.Value, function(shakeCf)
		Camera.CFrame = Camera.CFrame * shakeCf :: any
	end)

	NewCamShake:Start()
	NewCamShake:Shake((CameraShaker :: any).Presets[Preset]);

	return NewCamShake;
end

export type ClientProjectile = {
	SetSpeed: (self: ClientProjectile, Speed: number) -> (),
}

type MoveClass = {
	Disconnect: () -> (),
	SetSpeed: (Speed: number) -> (),
	Speed: number,
}
function EffectUtil:MoveProjectile(Model: Model, Size: vector, Speed: number, Time: number, Hit: (Target: any, ...any) -> (boolean), PassedParams: OverlapParams, Step_fn: (Delta: number, ...any) -> ()): MoveClass
	local Loop do
		local Class = {
			Speed = Speed,
		}
		local Max_Time = 0;
		local Params = World:GetEnemyColliderParams(true)

		if PassedParams then
			Params = PassedParams
		end

		Loop = RunService.PostSimulation:Connect(function(Delta: number)  
			local DeltaTime = Delta * World:GetSpeed()
			Max_Time += DeltaTime * World:GetSpeed()
			
			if Max_Time >= Time and Loop ~= nil then
				Loop:Disconnect()
				return;
			end

			Model:PivotTo(Model:GetPivot() * CFrame.new(0, 0, -DeltaTime * Class.Speed))
			if typeof(Step_fn) == 'function' then
				Step_fn(Delta)
			end

			--
			local PartBounds = workspace:GetPartBoundsInBox(Model:GetPivot(), Size :: any, Params :: any)
			if #PartBounds > 0 then
				local Targets = {};
				local ToStop = false;
				local AllInvulnerable = true;
				for _, Part in PartBounds do
					if not Part:HasTag(GameEnum.Boost_Effects.DODGE_FLOW_TRIGGER) and not Part:HasTag('Invulnerability') and not Part:HasTag('ClientAirborne') then
						AllInvulnerable = false;
					end

					if Part:HasTag('SharinganActive') and not Part:HasTag('_sharingan_no_dodge') then
						continue
					end

					local Target = (Enemies :: any):GetFromCollider(Part) or Characters:GetCharacterFromHitbox(Part)
					if Target then
						table.insert(Targets, Target)
					end
				end

				if AllInvulnerable or typeof(Hit) ~= 'function' then return end
				for _, Target in Targets do
					local Result = Hit(Target)
					if Result then
						ToStop = true
					end
				end

				if ToStop and Loop ~= nil then
					Loop:Disconnect()

					return;
				end
			end
		end)

		Class.SetSpeed = function(_, Amount: number)
			Class.Speed = Amount
		end

		Class.Disconnect = function()
			if Loop == nil then return end

			Loop:Disconnect()
		end

		return Class :: MoveClass
	end
end

function EffectUtil:ForModelParts(Model: Model, Functions: { [string]: (BasePart) -> () })
	if not Functions then
		return;
	end

	for _, Part in Model:GetChildren() do
		if Functions[Part.Name] then
			Functions[Part.Name](Part :: BasePart);
		end
	end

end

return EffectUtil
