--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Shinra Tensei: fast, short-lived orb projectile
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local HitData = Ability:FromData("Hit")

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)
		end},

		{Ability:FromData("Shoot_Time"), function()
			local Orb; do
				Orb = Ability:CreateMovingHitbox(Caster, Caster:GetPivot() * CFrame.new(0, 1, -5), vector.create(8, 8, 8), Ability:FromData("Projectile_Speed"), Ability:FromData("Projectile_Time"), function(Target)
					Orb:Destroy()

					if Ability:Hit(Caster, Target, HitData) then
						Rods:Impale(Caster, Target)
					end
				end, true)
			end
		end},
	})
end

return Ability
