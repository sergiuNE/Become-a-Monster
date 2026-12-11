--!strict
-- SoundBank: every sound this game uses, by role.
--
-- Opgebouwd met de roblox-sfx skill (v1 + geluidsaudit v2, 4 dec 2026) from a manifest whose every entry was
-- loaded and measured in Studio. Do not hand-edit: re-run the skill.
--
-- Every id below is a free Roblox Creator Store asset used BY ID. Nothing was
-- uploaded, so none of this touches the Open Cloud audio quota.
--
-- `length` is Sound.TimeLength as measured in Studio, never the toolbox
-- listing's duration field, which is wrong often enough to be dangerous.

export type Entry = {
	id: number,
	length: number,
	volume: number,
	looped: boolean,
	name: string,
	creator: string,
}

local SoundBank: { [string]: Entry } = {
	["zone_unlock"] = {
		id = 3454671965,
		length = 5.062,
		volume = 0.6,
		looped = false,
		name = "Badge Fanfare (victory.wav) - ROBLOX",
		creator = "Roblox",
	},
	["goal_done"] = {
		id = 113307491257691,
		length = 2.938,
		volume = 0.55,
		looped = false,
		name = "achievement-unlocked",
		creator = "creator store",
	},
	["combo"] = {
		id = 71945114870782,
		length = 0.54,
		volume = 0.35,
		looped = false,
		name = "level_up_jingle (V1.1)",
		creator = "Larsiopuw",
	},
	["reward"] = {
		id = 117904822279498,
		length = 1.333,
		volume = 0.5,
		looped = false,
		name = "Reward Chime",
		creator = "creator store",
	},
	["spin_win"] = {
		id = 122634008987470,
		length = 1.18,
		volume = 0.55,
		looped = false,
		name = "Level up jingle",
		creator = "supersonicultrainsti",
	},
	["spin_tick"] = {
		id = 76648782400374,
		length = 0.05,
		volume = 0.25,
		looped = false,
		name = "W18_Wheel_Tick",
		creator = "creator store",
	},
	["weather_rain"] = {
		id = 7127218501,
		length = 22.8,
		volume = 0.3,
		looped = true,
		name = "Light-Rain-Loop (actually loops)",
		creator = "j_rahf",
	},
	["weather_thunder"] = {
		id = 4961240438,
		length = 12.9,
		volume = 0.45,
		looped = false,
		name = "Thunder Rumble",
		creator = "camcool12354",
	},
	["ambience"] = {
		id = 138404826425077,
		length = 172.408,
		volume = 0.12,
		looped = true,
		name = "Forest Lullaby",
		creator = "DistrokidOfficial",
	},
	["boss_roar"] = {
		id = 110716346002611,
		length = 3.318,
		volume = 0.5,
		looped = false,
		name = "monster roar",
		creator = "jj_kaiju",
	},
	["brew"] = {
		id = 9120308662,
		length = 5.98,
		volume = 0.4,
		looped = false,
		name = "Underwater Bubbles 11 (SFX)",
		creator = "ProSoundEffects",
	},
	["candy_pickup"] = {
		id = 98585875176475,
		length = 0.47,
		volume = 0.32,
		looped = false,
		name = "collect sfx",
		creator = "MATT_992",
	},
	["hit"] = {
		id = 109359226723492,
		length = 1.49,
		volume = 0.4,
		looped = false,
		name = "cartoon bubble pop (was cartoon bonk: klonk als een aambeeld)",
		creator = "ad0xsus",
	},
	["music_boss"] = {
		id = 98757689536447,
		length = 198.832,
		volume = 0.18,
		looped = true,
		name = "BOSS BATTLE (OR MOVIE) CHASE SEQUENCE THEME MUSIC",
		creator = "DistrokidOfficial",
	},
	["music_hub"] = {
		-- rustiger en zachter (feedback 11 dec): eerder Cute Cat Adventure V op 0.22
		id = 9046598930,
		length = 163,
		volume = 0.14,
		looped = true,
		name = "Watching the Garden Grow (a)",
		creator = "APMOfficial",
	},
	["orb_pickup"] = {
		id = 3406813517,
		length = 1.895,
		volume = 0.5,
		looped = false,
		name = "Power_Up",
		creator = "thienbao2109",
	},
	["poof"] = {
		id = 15675055424,
		length = 2.7,
		volume = 0.45,
		looped = false,
		name = "Roblox_UI_Cute_Pop",
		creator = "Roblox",
	},
	["purchase"] = {
		id = 91735091370012,
		length = 0.7,
		volume = 0.5,
		looped = false,
		name = "UI synth_success",
		creator = "WillShockwave",
	},
	["reveal"] = {
		id = 3454671965,
		length = 5.062,
		volume = 0.5,
		looped = false,
		name = "Badge Fanfare (victory.wav) - ROBLOX",
		creator = "blepod",
	},
	["sword_swing"] = {
		id = 135315310485417,
		length = 0.653,
		volume = 0.35,
		looped = false,
		name = "sword-swing-whoosh-sound-effect-1-full-pack",
		creator = "Akin_TR",
	},
	["tame"] = {
		id = 108737612201173,
		length = 2.901,
		volume = 0.55,
		looped = false,
		name = "flag_celestial",
		creator = "kvakushechko",
	},
	["transform"] = {
		id = 9116421550,
		length = 1.42,
		volume = 0.55,
		looped = false,
		name = "Magic Transformation 6 (SFX)",
		creator = "ProSoundEffects",
	},
	["ui_click"] = {
		id = 15675059323,
		length = 0.371,
		volume = 0.4,
		looped = false,
		name = "Roblox_UI_Bright_Click",
		creator = "Roblox",
	},
	["ui_error"] = {
		id = 130976242036855,
		length = 0.231,
		volume = 0.3,
		looped = false,
		name = "peep-error-or-failure",
		creator = "creator store",
	},
}

return SoundBank
