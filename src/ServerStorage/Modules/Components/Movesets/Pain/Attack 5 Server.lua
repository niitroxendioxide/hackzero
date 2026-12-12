--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Shinra Tensei: 360 push, blows everyone around Pain away
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local Radius = Ability:FromData("Radius")
	local KnockSpeed = Ability:FromData("Knock_Speed")
	local KnockTime = Ability:FromData("Knock_Time")

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)
		end},

		{Ability:FromData("Push_Time"), function()
			local Center = Caster:GetPivot().Position

			Ability:CreateHitbox(Caster, vector.zero, vector.create(Radius * 2, 12, Radius * 2), function(Target)
				-- box hitbox, keep it round
				local Away = Target:GetPivot().Position - Center
				Away = Vector3.new(Away.X, 0, Away.Z)
				if Away.Magnitude > Radius then
					return
				end

				if not Ability:Hit(Caster, Target, Ability:FromData("Hit")) then
					return
				end

				Rods:Impale(Caster, Target)
				if tostring(Target) ~= 'ServerAgentClass' then
					return
				end

				-- same linear movement trick as the Attack 4 pull, just outward
				local Velocity = (if Away.Magnitude > 0.1 then Away.Unit else Caster:GetPivot().LookVector) * KnockSpeed
				Target.__Character:AddLinearMovement(Velocity, KnockTime)
				Ability:Effect("Pain_Pull", {Target, Velocity, KnockTime}, {Target.__Player_Assigned})
			end)
		end},
	})
end

return Ability
