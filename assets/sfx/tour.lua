-- roblox-sfx: play the whole bank out loud, spaced by each sound's real length.
-- Generated. Studio plays Sounds in edit mode, so this needs no playtest.
-- Returns immediately and schedules the rest with task.delay, because
-- execute_luau drops its output if the script yields.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFX")
if not root then
	return "run install.lua first"
end

local TOUR = {
	{ role = "ambience", length = 172.408 },
	{ role = "boss_roar", length = 3.318 },
	{ role = "brew", length = 2.411 },
	{ role = "candy_pickup", length = 0.478 },
	{ role = "hit", length = 0.609 },
	{ role = "music_boss", length = 198.832 },
	{ role = "music_hub", length = 176.88 },
	{ role = "orb_pickup", length = 1.895 },
	{ role = "poof", length = 0.26 },
	{ role = "purchase", length = 1.045 },
	{ role = "reveal", length = 5.062 },
	{ role = "sword_swing", length = 0.653 },
	{ role = "tame", length = 2.901 },
	{ role = "transform", length = 3.397 },
	{ role = "ui_click", length = 0.371 },
	{ role = "ui_error", length = 0.688 },
}

local GAP = 0.4
local at = 0
for _, e in ipairs(TOUR) do
	local offset = at
	task.delay(offset, function()
		local s = root:FindFirstChild(e.role)
		if s and s:IsA("Sound") then
			s.TimePosition = 0
			s:Play()
			print(string.format("%5.1fs  %s", offset, e.role))
		end
	end)
	at += e.length + GAP
end

return string.format("touring %d sounds over %.1f seconds - listen", #TOUR, at)
