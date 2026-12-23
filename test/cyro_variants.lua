-- Fixed robustness panel: different spellings of the same 138 historical
-- references. Keep the transform and denominator independent of engine output.
local review = arg[1] == "--review"
ADDON_DIR = review and arg[2] or "."
dofile("test/harness.lua")
PBsTranslateX.SetCyrodiilPriority(true)
local held = {fresh=true, unseen=true, novel=true, blind=true}
local abbreviations = {
	you="u", your="ur", please="pls", people="ppl", group="grp", groups="grps",
	about="abt", around="arnd", probably="prolly", minutes="mins", minute="min",
	seconds="secs", hours="hrs", queue="q", north="n", south="s", west="w", east="e",
	anyone="any1", another="anothr", someone="some1", before="b4", because="bc",
	through="thru", two="2", three="3", four="4", five="5",
	["and"]="&", ["until"]="til", right="rt", thanks="thx",
}
local function compact(s)
	return (s:gsub("%a+", abbreviations))
end
local function unpunctuated(s)
	return (s:gsub("[,.] +"," "))
end
local panels = {base={0,0},shorthand={0,0},joined={0,0},mixed={0,0}}
local function check(label, source, ja)
	local score = panels[label]
	score[2] = score[2]+1
	local out, reason, stats = PBS_TRANSLATE_X:TranslateLine(source)
	assert(reason ~= "error", source)
	if out == ja and stats.unknown == 0 then score[1] = score[1]+1
	elseif review and arg[3] == label then print(source, out or reason, ja) end
end
for row in io.lines("test/data/cyro_review.tsv") do
	local cycle, en, ja = row:match("^([a-z]+)\t[a-z]+\t([^\t]+)\t([^\t]+)$")
	if held[cycle] then
		local plain = en:lower()
		local short, joined = compact(plain), unpunctuated(plain)
		check("base", en, ja)
		if short ~= plain then check("shorthand", short, ja) end
		if joined ~= plain then check("joined", joined, ja) end
		if short ~= plain and joined ~= plain then check("mixed", unpunctuated(short), ja) end
	end
end
local floor = {base={138,138}, shorthand={83,86}, joined={81,83}, mixed={50,52}}
for _, name in ipairs({"base","shorthand","joined","mixed"}) do
	local counts = panels[name]
	print(name,counts[1].."/"..counts[2])
	if not review then assert(counts[2] == floor[name][2] and counts[1] >= floor[name][1], name) end
end
