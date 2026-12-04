--!strict
-- Weer (TikTok-tip): de server kiest het weer, de client tekent het en laat het zacht overgaan.
-- workspace-attributen (repliceren naar iedereen):
--   Weather   : "Clear" | "Rain" | "Storm" | "Fog"
--   Lightning : teller, +1 bij elke flits (alleen bij Storm)
-- Effect op het spel: Rain/Storm = Candy Rain, Fog = gouden wezens (3x snoep).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CandyService = require(script.Parent.CandyService)
local CreatureService = require(script.Parent.CreatureService)

local W = Config.Weather
local WeatherService = {}
local rng = Random.new()

local function pickNext(current: string): string
	local total = 0
	for id, st in W.states do
		if id ~= current then
			total += st.weight
		end
	end
	local r = rng:NextNumber() * total
	for id, st in W.states do
		if id ~= current then
			r -= st.weight
			if r <= 0 then
				return id
			end
		end
	end
	return "Clear"
end

function WeatherService.set(id: string)
	if not W.states[id] then
		return
	end
	workspace:SetAttribute("Weather", id)
	if id == "Fog" then
		CreatureService.goldenWave()
	end
end

function WeatherService.init()
	workspace:SetAttribute("Weather", "Clear")
	workspace:SetAttribute("Lightning", 0)

	-- weer wisselen: na helder altijd iets anders, na ander weer meestal terug naar helder
	task.spawn(function()
		task.wait(W.firstClearSeconds)
		while true do
			local cur = workspace:GetAttribute("Weather") :: string
			local nextId = if cur ~= "Clear" and rng:NextNumber() < 0.7 then "Clear" else pickNext(cur)
			WeatherService.set(nextId)
			local d = W.states[nextId].duration
			task.wait(rng:NextNumber(d[1], d[2]))
		end
	end)

	-- Candy Rain
	task.spawn(function()
		while true do
			local cur = workspace:GetAttribute("Weather") :: string
			local every = W.candyRain[cur]
			if every then
				CandyService.rainDrop()
				task.wait(every)
			else
				task.wait(1)
			end
		end
	end)

	-- bliksem
	task.spawn(function()
		while true do
			task.wait(rng:NextNumber(W.lightningEvery[1], W.lightningEvery[2]))
			if workspace:GetAttribute("Weather") == "Storm" then
				workspace:SetAttribute("Lightning", ((workspace:GetAttribute("Lightning") :: number?) or 0) + 1)
			end
		end
	end)
end

return WeatherService
