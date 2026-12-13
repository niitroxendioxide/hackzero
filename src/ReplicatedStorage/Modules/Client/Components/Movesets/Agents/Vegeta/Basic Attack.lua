--
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local GameEnum = require(Shared.GameEnum) 
local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Client.Classes.Ability)

--
const HIT_EFFECT = {Highlight = true, Audio = 'General/Effects/Hit_Punch'}

local Ability = AbilityClass.new(true)

Ability:ConnectHook(GameEnum.AbilityHooks.BeforeBeginConnection, function(Agent)
	Ability:Increase(Agent, 'Count', {Limit = 3})
end)

const function HandleKiCharge(Caster: Types.ClientAgent)
	Ability:Save(Caster, "Charging", true)

	const StopIt = Ability:Get(Caster, "KiChargeAnim")
	if typeof(StopIt) == 'function' then
		StopIt()
	end

	local Track = Ability:PlayAnimation(Caster, "Vegeta.Abilities.M1.Startup", {Active_Time = 0.45, Fade = .175})
	local HasCharged = false;
	const Clock = os.clock();
	Caster:SwitchState('Attacking', 1e12)

	local SwitchedOff = false;

	while Ability:Get(Caster, "Charging") == true do
		if SwitchedOff and Caster:IsActive() then
			break
		end

		if not HasCharged and (os.clock() - Clock) > 0.3 then
			Track:Stop(.125)
			Track = Ability:PlayAnimation(Caster, "Vegeta.Abilities.M1.Loop", {})
			Caster:AddTag('HoldingKiCharge', 1e12)
			Ability:Effect("Vegeta_KiCharge", Caster)
			Ability:Save(Caster, "KiChargeAnim", function()
				Track:Stop(.125)
				Ability:Save(Caster, "KiChargeAnim", nil)
			end)
			HasCharged = true; 
		end

		if not Caster:IsActive() then
			SwitchedOff = true
		end

		task.wait()
	end

	
	Caster:SwitchState('Idle', 0)
	Track:Stop(.125)

	Caster:RemoveTag('HoldingKiCharge')

	return HasCharged
end

function Ability:Play(Caster: Types.Caster, _, State, Context)

	if State == 'Release' then
		Ability:Save(Caster, "Charging", false)

		return;
	else
		const Charged = HandleKiCharge(Caster)
		if Charged then return end;
	end

	local M1_Count = Ability:Get(Caster, 'Count')

	if Ability:Get(Caster, 'M1_Track') then
		Ability:Get(Caster, 'M1_Track'):Stop(0.125)
	end

	--
	const Sequence = Ability:Begin(Caster, {
		{0, function()
			Ability:PlayAnimation(Caster, 'Vegeta.Abilities.M1.'..M1_Count , {
				Fade = .1,
			})
		end}
	}, true)

	for i = 0, 1, 0.1 do
		const Attack_Data = Ability:FromData("Attack_Data", M1_Count + i)
		if Attack_Data == nil then
			continue
		end

		Ability:UseAttackData(Sequence, Caster, Attack_Data, M1_Count ~= 3 and {
			Size = vector.create(6, 6, 6),
			Offset = vector.create(0, 0, -3),
			Hit_Function = function(Target)
				Ability:Hit(Caster, Target, {EffectData = HIT_EFFECT})
			end
		} or nil)
	end

	if M1_Count == 3 then
		const Start = Ability:FromData("Attack_Data", 3)[2]
		const Interval = Ability:FromData("Ki_Blast_Interval")

		for i = 0, 2 do
			Sequence:Add(Start + i * Interval, function()
				Ability:Effect("Vegeta_KiBlast", Caster, i % 2 == 1)
			end)
		end
	end

	Sequence:Start()
end

return Ability