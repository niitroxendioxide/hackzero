--
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Modules.Shared
local Client = ReplicatedStorage.Modules.Client

local Types = require(Shared.Types)
local AbilityClass = require(Client.Classes.Ability)

---- Shinra Tensei: glass orb with orbiting rocks, fired as a projectile
local Ability = AbilityClass.new(true)

function Ability:Play(Enemy: Types.EnemyClass)
	local Attack_Time = Ability:FromData('Attack_State_Time')

	Ability:Begin(Enemy, {
		{0, function()
			Enemy:SwitchState('Attacking', Attack_Time / (Ability:FromData('Speed') or 1))

			Ability:PlayAnimation(Enemy, 'Pain.Abilities.ShinraTenseiBasic', {
				Speed = Ability:FromData('Animation_Speed'),
				Fade = .1,
				Active_Time = Attack_Time,
			})

			Ability:Effect('Pain_Attack1', Enemy, 'Charge')
		end,},

		{Ability:FromData('Shoot_Time'), function()
			Ability:Effect('Pain_Attack1', Enemy, 'Shoot', Ability:FromData('Projectile_Speed'), Ability:FromData('Projectile_Time'))
		end,},
	})
end

return Ability
