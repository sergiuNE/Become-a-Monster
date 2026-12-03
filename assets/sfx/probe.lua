-- roblox-sfx: create every candidate Sound. Generated, do not hand-edit.
local SoundService = game:GetService("SoundService")

local root = SoundService:FindFirstChild("SFXProbe")
if not root then
	root = Instance.new("Folder")
	root.Name = "SFXProbe"
	root.Parent = SoundService
end
root:ClearAllChildren()

local SPEC = {
	{ role = "music_hub", ids = { 124476357052829, 80068427437158, 112304405690151, 102222938356275, 86747462984061 } },
	{ role = "music_boss", ids = { 98757689536447, 71096548712027, 139997523791273, 129915709941550, 116723113985378 } },
	{ role = "ambience", ids = { 138404826425077, 139786277679262, 9112835056, 9112835068, 91349582274593 } },
	{ role = "candy_pickup", ids = { 93529351909119, 113730061669739, 4612375051, 75734523213145, 4612374807 } },
	{ role = "sword_swing", ids = { 135315310485417, 5789211405, 118431566107728, 138269694368715, 82889623735537 } },
	{ role = "hit", ids = { 130310699595980, 115965818546764, 115797572751931, 88494822059299, 126686535555230 } },
	{ role = "poof", ids = { 101988252664265, 98224236490759, 139110503374099, 105117646309192, 81247281760045 } },
	{ role = "orb_pickup", ids = { 3406813517, 107705845357163, 130114397986399, 133977339172345, 74093722719233 } },
	{ role = "tame", ids = { 124113820339492, 106443875576213, 108737612201173, 85146507183955, 4612374393 } },
	{ role = "brew", ids = { 9113603652, 9120305560, 9120341147, 9120348019, 97509094992214 } },
	{ role = "reveal", ids = { 3454671965, 9067124098, 1836473422, 5238114915, 1836473398 } },
	{ role = "transform", ids = { 104896783166331, 9116421550, 9116426727, 9116423786, 9116421639 } },
	{ role = "boss_roar", ids = { 133651202885353, 116576934219692, 110716346002611, 9113980319, 135109687089247 } },
	{ role = "ui_click", ids = { 15675059323, 15675032796, 88442833509532, 87437544236708, 116080744084010 } },
	{ role = "ui_error", ids = { 91501650514390, 96076237507837, 104705182812010, 113721818600044, 127089039153649 } },
	{ role = "purchase", ids = { 120891770644830, 134810204798705, 111773238101465, 90531793028786, 101396758527961 } },
}

local made = 0
for _, role in ipairs(SPEC) do
	local folder = Instance.new("Folder")
	folder.Name = role.role
	folder.Parent = root
	for _, id in ipairs(role.ids) do
		local s = Instance.new("Sound")
		s.Name = tostring(id)
		s.SoundId = "rbxassetid://" .. tostring(id)
		s.Volume = 0
		s.Parent = folder
		made += 1
	end
end

return string.format("created %d sounds across %d roles", made, #SPEC)
