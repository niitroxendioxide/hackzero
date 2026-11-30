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
				Cooldown = 3,
				Range = 20,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 1.2,
				Attack_Warning = 0.2,

				Hit = {
					Damage = 60,
					Stun = 0.6,
				},
			},
		},

		-- Banshō Ten'in: Jidō
		['Attack 2'] = {
			Base = {
				Cooldown = 5,
				Range = 60,
				Speed = 1,
				Animation_Speed = 1,

				Attack_State_Time = 2.2,
				Attack_Warning = 0.1,

				Rocks = 4,
				Rock_Speed = 90,

				Hit = {
					Damage = 35,
					Stun = 0.35,
				},
			},
		},
	},
}
