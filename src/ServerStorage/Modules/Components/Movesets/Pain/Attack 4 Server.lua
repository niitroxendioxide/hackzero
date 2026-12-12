--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService('ServerStorage')

local Shared = ReplicatedStorage.Modules.Shared
local Classes = ServerStorage.Modules.Classes

local Types = require(Shared.Types.Abilities)
local AbilityClass = require(Classes.Combat.ServerAbility)
local Rods = require(script.Parent.PainRods)

---- Banshō Ten'in: pulls whoever is in front, then stabs them with a rod
local Ability = AbilityClass.new()

function Ability:Play(Caster: Types.GenericCaster): ()
	local AttackStateTime = Ability:FromData("Attack_State_Time")
	local Range = Ability:FromData("Range")
	local PullDuration = Ability:FromData("Pull_Duration")

	-- maxed daze cancels the rest of the move (and drops Unstoppable, see ServerEnemy:EnterDazedState)
	local function Dazed()
		return Caster.__Status:IsKnocked()
	end

	Ability:Begin(Caster, {
		{0, function()
			Caster:SwitchState("Attacking", AttackStateTime)

			-- still takes damage, but can't be grabbed and plays no hit anims
			Caster:AddTag('Unstoppable', AttackStateTime)
		end},

		{Ability:FromData("Pull_Time"), function()
			if Dazed() then
				return
			end

			Ability:CreateHitbox(Caster, vector.create(0, 0, -Range / 2), vector.create(6, 8, Range), function(Target)
				if not Ability:Hit(Caster, Target, Ability:FromData("Pull_Hit")) then
					return
				end

				Rods:Impale(Caster, Target)
				if tostring(Target) ~= 'ServerAgentClass' then
					return
				end

				-- linear velocity into a spot in front of Pain, same on server sim and the owner's client
				local Offset = (Caster:GetPivot() * CFrame.new(0, 0, -3)).Position - Target:GetPivot().Position
				local Velocity = Vector3.new(Offset.X, 0, Offset.Z) / PullDuration

				Target.__Character:AddLinearMovement(Velocity, PullDuration)
				Ability:Effect("Pain_Pull", {Target, Velocity, PullDuration}, {Target.__Player_Assigned})
			end)
		end},

		{Ability:FromData("Stab_Time"), function()
			if Dazed() then
				return
			end

			Ability:CreateHitbox(Caster, vector.create(0, 0, -3), vector.create(5, 6, 5), function(Target)
				if Ability:Hit(Caster, Target, Ability:FromData("Hit")) then
					Rods:Impale(Caster, Target)
				end
			end)
		end},
	})
end

return Ability
