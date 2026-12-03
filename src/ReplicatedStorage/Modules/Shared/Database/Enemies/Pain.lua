return {
	Display_Name = 'Pain',
	Is_Boss = true,

	Appearance = {
		Height = 3
	},

	--
	Stats = {
		Health = 656,
		Attack = 127,
		Defense = 37,
		Daze = 70,
		Daze_Length = 10,

		Weakness = {},
		Strength = {'Antimatter'},

		--
		Daze_Multiplier = 150,
		Daze_Resistance = 71,
		Resistance = 35,

		Affliction_Facility = 11,
		Affliction_Aptitude = 96,

		Movement_Speed = 8,
	},

	Level_Stats = {
		Health = 36597,
		Daze = 79.5,
		Attack = 17.3,
		Defense = 6.36,
	},

	Moveset_Data = {
		-- Shinra Tensei
		['Attack 1'] = {
			Base = {
				Cooldown = 1.5,
				Range = 45,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 1.2,
				Attack_Warning = 0.05, -- warn right away, first hit 0.4s+ later

				Shoot_Time = 0.6,
				Projectile_Speed = 110,
				Projectile_Time = 0.5,

				Hit = {
					Damage = 60,
					Stun = 0.6,
				},
			},
		},

		-- Banshō Ten'in: Jidō
		['Attack 2'] = {
			Base = {
				Cooldown = 4,
				Range = 60,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 2.2,
				Attack_Warning = 0.05,

				Rocks = 4,
				Rock_Speed = 90,

				Hit = {
					Damage = 35,
					Stun = 0.35,
				},
			},
		},

		-- Black Receiver rods planted then launched with Shinra Tensei
		['Attack 3'] = {
			Base = {
				Cooldown = 4,
				Range = 40,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 1.6,
				Attack_Warning = 0.05,

				Plant_Time = 0.5,
				Launch_Time = 1,

				Rods = 3,
				Enraged_Rods = 6, -- at 50% hp or less
				Y_Distance = 10, -- Y center, in front of Pain
				Arm_Length = 3,
				Rod_Speed = 80,
				Rod_Time = 0.6,

				Hit = {
					Damage = 40,
					Stun = 0.4,
				},
			},
		},

		-- Banshō Ten'in pull into a rod stab
		['Attack 4'] = {
			Base = {
				Cooldown = 4,
				Range = 30,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 1.4,
				Attack_Warning = 0.05,

				Pull_Time = 0.45,
				Pull_Duration = 0.25,
				Stab_Time = 0.85,

				Pull_Hit = {
					Damage = 10,
					Stun = 0.8,
				},

				Hit = {
					Damage = 70,
					Stun = 0.6,
				},
			},
		},
	},
}
