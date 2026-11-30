--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Shinra Tensei
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local HitData = Ability:FromData("Hit")

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)
		end},

		{0.6, function()
			Ability:CreateHitbox(Caster, vector.create(0, 0, -10), vector.create(12, 8, 20), function(Target)
				if Ability:Hit(Caster, Target, HitData) then
					Rods:Impale(Caster, Target)
				end
			end)
		end},
	})
end

return Ability
