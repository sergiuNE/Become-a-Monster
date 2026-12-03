--!strict
-- Headless testrunner: `lune run test` vanuit de projectmap.
-- Draait elke tests/*.spec.luau; een test slaagt tenzij hij een fout gooit.

local fs = require("@lune/fs")
local process = require("@lune/process")

local passed, failed = 0, 0
for _, fileName in fs.readDir("tests") do
	if not fileName:match("%.spec%.luau$") then
		continue
	end
	local ok, spec = pcall(require, "../tests/" .. fileName:gsub("%.luau$", ""))
	if not ok then
		failed += 1
		print(`FAIL {fileName} (laden mislukt): {spec}`)
		continue
	end
	for name, fn in spec :: { [string]: () -> () } do
		local tOk, err = pcall(fn)
		if tOk then
			passed += 1
			print(`PASS {fileName} :: {name}`)
		else
			failed += 1
			print(`FAIL {fileName} :: {name}\n     {err}`)
		end
	end
end
print(`\n{passed} geslaagd, {failed} mislukt`)
process.exit(if failed > 0 then 1 else 0)
