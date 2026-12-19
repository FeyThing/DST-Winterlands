local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local AddPrefabPostInit = ENV.AddPrefabPostInit

-- Inventory Helpers

local POLAR_WALKHELPERS = {
	--	Benefitial
	cane = 					{slowtime = 2},
	orangestaff = 			{slowtime = 4},
	armor_wintersfeastbug = {tags = {"polarsnowimmunity"}},
	armordragonfly = 		{tags = {"polarimmunity"}},
	beargervest = 			{tags = {"polarimmunity", "polarsnowimmunity"}},
	raincoat = 				{slowtime = 4},
	sweatervest = 			{slowtime = 4},
	trunkvest_summer = 		{slowtime = 6, tags = {"polarimmunity"}},
	trunkvest_winter =		{slowtime = 8, tags = {"polarimmunity"}},
	walking_stick = 		{slowtime = 6},
	catcoonhat = 			{slowtime = 4},
	deserthat = 			{slowtime = 2},
	
	--	Bad!!
	armormarble = 			{slowtime = -2},
	backpack = 				{slowtime = -1},
	--candybag = 			{slowtime = -1},
	icehat = 				{slowtime = -2},
	--icepack = 			{slowtime = -1},
	krampus_sack = 			{slowtime = -1},
	piggyback = 			{slowtime = -2},
	--seedpouch = 			{slowtime = -1},
	
	--	Mod Compat
	armor_snakeskin = 		{slowtime = 4},
	armor_windbreaker = 	{slowtime = 4},
	blubbersuit = 			{slowtime = 8, tags = {"polarimmunity"}},
	snakeskinhat = 			{slowtime = 2},
	tarsuit = 				{slowtime = 6, tags = {"polarimmunity"}},
}

for prefab, data in pairs(POLAR_WALKHELPERS) do
	AddPrefabPostInit(prefab, function(inst)
		if data.tags then
			for i, v in ipairs(data.tags) do
				inst:AddTag(v) -- "polarimmunity" prevents only debuff, "polarsnowimmunity" is for slowdown (only)
			end
		end
		
		if not TheWorld.ismastersim then
			return
		end
		
		if inst.components.equippable and data.slowtime then
			inst.components.equippable.polar_slowtime = data.slowtime -- Peak slowdown delayers (or makes it worse)
		end
	end)
end

--	Adding slowdown to creatures that deserve it. Bouncing, hopping... all the funny walking mobs typically gets away with it, or if they're very large or cool, chilly even

local POLAR_WALKERS = {
	"babybeefalo", "otter", "krampus", "pigguard", "pigman", "rocky", "rocky_boss", "wanderingtrader",
	"bernie_active", "critter_bulbin", "critter_eets", "critter_kitten", "critter_lamb", "critter_perdling", "critter_puppy", "salty_dog", "wobysmall",
	"hermitcrab", "storage_robot", "wagdrone_rolling", "wx78_possessedbody",
	"carnival_crowkid", "carnival_host", "gingerbreadpig", "gingerbreadwarg", "pigelitefighter1", "pigelitefighter2", "pigelitefighter3", "pigelitefighter4",
	"crabking_mob", "crabking_mob_knight", "merm", "merm_lunar", "mermguard", "mermguard_lunar", "squid", "slurtle", "snurtle",
	"spider", "spider_dropper", "spider_healer", "spider_hider", "spider_moon", "spider_spitter", "spider_warrior", "spider_water", "spiderqueen",
	"birchnutdrake", "carrat", "deer", "dustmoth", "fruitdragon", "grassgator", "grassgekko", "monkey", "powder_monkey", "prime_mate", "smallbird",
	"hedgehound", "hound", "firehound", "mutatedhound", "warg", "warglet",
	"catcoon", "kitcoon_decidious", "kitcoon_desert", "kitcoon_forest", "kitcoon_grass", "kitcoon_marsh", "kitcoon_moon", "kitcoon_rocky", "kitcoon_savanna", "kitcoon_yot", "ticoon",
	"mandrake_active", "mossling", "mushgnome", "perd", "spat", "stalker_minion1", "stalker_minion2", "vault_crawler",
	"lightcrab", "wobster_sheller_land", "wobster_moonglass_land",
	
	--	Mod Compat 		(TODO: recheck this later, some of these prefabs might be renamed, also, VERY HOT modded creatures could be melting snow instead of slowed by it...)
	"babyox", "crab", "crocodog", "doydoy", "doydoybaby", "lobster", "poisoncrocodog", "primeape", "snake", "snake_poison", "scorpion", "sharkitten", "tropical_spider_warrior", "watercrocodog", "wildbore",
	"adult_flytrap", "antman", "antman_warrior", "mandrakeman", "mean_flytrap", "pangolden", "pigbandit", "pog", "rabid_beetle", "snake_amphibious", "thunderbird", "weevole",
	"pigman_banker", "pigman_beautician", "pigman_collector", "pigman_farmer", "pigman_florist", "pigman_hatmaker", "pigman_hunter", "pigman_mayor", "pigman_mechanic", "pigman_miner", "pigman_professor", "pigman_queen", "pigman_storeowner", "pigman_usher", "pigman_royalguard", "pigman_royalguard_2",
	"aphid", "hound_lightning", "magmahound", "spider_trapdoor", "spider_trapdoor_hooded", "snaildrake_slime", "snaildrake_magma", "hoodedwidow", "uncompromising_rat", "uncompromising_packrat",
}

for i, v in pairs(POLAR_WALKERS) do
	AddPrefabPostInit(v, function(inst)
		if not TheWorld.ismastersim then
			return
		end
		
		inst:AddComponent("polarwalker")
	end)
end