--[[
    Gomu Gomu no Axe - client half. Wind-up, then a big smash a few studs in front.
    TODO: animation (none hooked up yet).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local Animation = require(ReplicatedStorage.Modules.Client.Libraries.Animation)
local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Client.Classes.Ability)

--
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.ClientAgent, _, _, Context)
	const Cleanup = Ability:Get(Caster, 'M1_Cleanup')
	if Cleanup then
		Cleanup()
	end

	const Attack_State_Time = Ability:FromData("Attack_State_Time")
	const Smash_Time = Ability:FromData("Smash_Time")
	const Smash_Offset = Ability:FromData("Smash_Offset")
	const Smash_Size = Ability:FromData("Smash_Size")

	local Track: AnimationTrack = nil;
	const AnimId = "Luffy.Abilities.Dodge.Axe"
	const Obj = Animation:GetAnim("Characters."..AnimId)
	const BpAnims = {}
	const function StopAnims() for _, v in BpAnims do v:Stop() end end
	const function AddAnim(T: AnimationTrack) 
		if Track then
			Track.Stopped:Once(function()
				T:Stop()
			end)
		end

		table.insert(BpAnims, T) 
	end

	Ability:Save(Caster, "M1_Cleanup", StopAnims)

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState(Types.CHARACTER_STATES.Attacking, Attack_State_Time)
			Track = Ability:PlayAnimation(Caster, AnimId, {
				Fade = .1
			})

			for _, Object in Caster:GetModel():FindFirstChild("Parts"):GetChildren() do
				if Object.Name ~= 'RightLeg' then
					continue
				end

				const V = Animation:Play(Object, Obj)
				AddAnim(V)
			end

			if Context and Context.Target then
				Caster:LookAtTarget(Context.Target)
			end
		end},

		{Smash_Time, function()
			Ability:Effect("Luffy_Axe", Caster:GetPivot() * CFrame.new(Smash_Offset))

			Ability:CreateHitbox(Caster, Smash_Offset, Smash_Size, function(Enemy)
				Ability:Hit(Caster, Enemy, {EffectData = {Highlight = true}})
			end)
		end},
	})
end

return Ability
