---
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Assets = ReplicatedStorage.Assets.Effects.Agents
local Shared = ReplicatedStorage.Modules.Shared

local Types = require(Shared.Types.Abilities)
local Effects = require(Shared.Utility.Effects)

-- visual only: the server spawns its own matching moving hitbox (speed 120, lifetime 1)
---
return function(
	Caster: Types.ClientAgent,
	LeftSide: boolean
): ()
	const Origin = Caster:GetModel():GetPivot() * CFrame.new(0.85 * (LeftSide and -1 or 1), 0.76, -2.5)

	const ShootVFX = Effects:Create(Assets.Vegeta.ShootKiBlast, 1)
	ShootVFX:PivotTo(Origin)
	Effects:Emit(ShootVFX)

	const Blast = Effects:Create(Assets.Vegeta.KiBlast, 2)
	Blast:PivotTo(Origin)

	local Cleaned = false
	local function CleanUp()
		if Cleaned then
			return
		end

		Cleaned = true
		Effects:Toggle(Blast, false)
		Effects:Tween(Blast.Ball, {.15}, {Size = vector.zero})
	end

	Effects:MoveProjectile(Blast, vector.create(4, 4, 0), 120, 1, function(): boolean
		CleanUp()

		const HitVFX = Effects:Create(Assets.Vegeta.KiBlastHit, 1)
		HitVFX:PivotTo(Blast:GetPivot())
		Effects:Emit(HitVFX)

		return true
	end)

	task.delay(1, CleanUp)
end
