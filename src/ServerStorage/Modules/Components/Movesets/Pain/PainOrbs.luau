--[[
    Shinra Tensei orbs, shared by Attack 1 (1 shot) and Attack 6 (3 shot fan).
    Each shot goes to the clients through the effect, with how many are left so they
    can charge the next orb (with its rocks) in the gap.
]]
local Rods = require(script.Parent.PainRods)

local Orbs = {}

function Orbs:Play(Ability, Caster)
	local HitData = Ability:FromData("Hit")
	local Speed = Ability:FromData("Projectile_Speed")
	local Time = Ability:FromData("Projectile_Time")
	-- FromData gives 0 for missing keys, Attack 1 has no burst data
	local Shots = math.max(Ability:FromData("Shots"), 1)
	local Delay = Ability:FromData("Burst_Delay")
	local Spread = Ability:FromData("Burst_Spread")

	local Frames = {
		{0, function()
			Caster:SwitchState("Attacking", Ability:FromData("Attack_State_Time") + (Shots - 1) * Delay)
		end},
	}

	for i = 1, Shots do
		-- left to right, centered on 0
		local Angle = (i - (Shots + 1) / 2) * Spread

		table.insert(Frames, {Ability:FromData("Shoot_Time") + (i - 1) * Delay, function()
			local From = Caster:GetPivot() * CFrame.Angles(0, math.rad(Angle), 0) * CFrame.new(0, 1, -5)

			Ability:Effect("Pain_Attack1", {Caster:GetId(), 'Shoot', Speed, Time, Angle, Shots - i}, true)

			local Orb; do
				Orb = Ability:CreateMovingHitbox(Caster, From, vector.create(8, 8, 8), Speed, Time, function(Target)
					Orb:Destroy()

					if Ability:Hit(Caster, Target, HitData) then
						Rods:Impale(Caster, Target)
					end
				end, true)
			end
		end})
	end

	Ability:Begin(Caster, Frames)
end

return Orbs
