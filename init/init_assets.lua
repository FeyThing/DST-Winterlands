GLOBAL.POLAR_ATLAS = MODROOT.."images/polarimages.xml"

Assets = {
	Asset("IMAGE", "images/polarimages.tex"),
	Asset("ATLAS", "images/polarimages.xml"),
	Asset("ATLAS_BUILD", "images/polarimages.xml", 256),
	
	Asset("IMAGE", "images/polarminimap.tex"),
	Asset("ATLAS", "images/polarminimap.xml"),
	
	-- UI
	Asset("IMAGE", "images/cookbook_polar.tex"),
	Asset("ATLAS", "images/cookbook_polar.xml"),
	
	Asset("IMAGE", "images/scrapbook_polar.tex"),
	Asset("ATLAS", "images/scrapbook_polar.xml"),
	
	Asset("ATLAS", "images/crafting_menu_polar.xml"),
	Asset("IMAGE", "images/crafting_menu_polar.tex"),
	
	Asset("ATLAS", "images/button_winter_carny_xlong.xml"),
	Asset("IMAGE", "images/button_winter_carny_xlong.tex"),
	
	Asset("ANIM", "anim/meter_polar_over.zip"),
	Asset("ANIM", "anim/polarstorm_over.zip"),
	Asset("ANIM", "anim/wanda_timefreeze_over.zip"),
	
	Asset("ANIM", "anim/polar_amulet_ui.zip"),
	
	Asset("ANIM", "anim/ui_polarfleasack_2x5.zip"),
	
	Asset("IMAGE", "images/rain_polar.tex"), -- Combined Status worldtemp compat
	Asset("ATLAS", "images/rain_polar.xml"),
	
	Asset("ANIM", "anim/polarstatus_wx.zip"),
	Asset("ANIM", "anim/polarstatus_wx_chest.zip"),
	Asset("ANIM", "anim/wx_polarchips.zip"),
	
	Asset("ANIM", "anim/polarcalendar.zip"),
	Asset("ANIM", "anim/polarcalendar_icons.zip"),
	Asset("ANIM", "anim/polarcalendar_temp_anims.zip"),
	
	-- Shaders / Shades
	Asset("SHADER", "shaders/snowed.ksh"),
	Asset("IMAGE", "images/polarpillar.tex"),
	
	-- Anims / Builds
	Asset("ANIM", "anim/player_beartrap_snared.zip"),
	Asset("ANIM", "anim/player_emotes_snowangel.zip"),
	Asset("ANIM", "anim/player_flea_itchy.zip"),
	Asset("ANIM", "anim/player_polarcast.zip"),
	Asset("ANIM", "anim/player_winterfists.zip"),
	
	Asset("ANIM", "anim/bird_cage_polar_anims.zip"),
	Asset("ANIM", "anim/hermitcrab_tea_polar.zip"),
	Asset("ANIM", "anim/polar_mist.zip"),
	Asset("ANIM", "anim/rain_meter_polar_anims.zip"),
	Asset("ANIM", "anim/winter_meter_polar_anims.zip"),
	Asset("ANIM", "anim/walrus_polar_anims.zip"),
	
	Asset("ANIM", "anim/dirt_to_polar_builds.zip"),
	Asset("ANIM", "anim/polar_snow.zip"),
	Asset("ANIM", "anim/polar_snowman_decor.zip"),
	Asset("ANIM", "anim/tree_rock_polar.zip"),
	
	-- Sounds
	Asset("SOUNDPACKAGE", "sound/polarsounds.fev"),
	Asset("SOUND", "sound/polarsounds.fsb"),
}

AddMinimapAtlas("images/polarminimap.xml")

--	Inventory Images

local ITEMS = {
	"antler_tree_stick",
	"arctic_fool_fish",
	"armorpolar",
	"bluegem_overcharged",
	"bluegem_shards",
	"boat_ice_item",
	"chesspiece_emperor_penguin_fruity",
	"chesspiece_emperor_penguin_fruity_moonglass",
	"chesspiece_emperor_penguin_fruity_sketch",
	"chesspiece_emperor_penguin_fruity_stone",
	"chesspiece_emperor_penguin_juggle",
	"chesspiece_emperor_penguin_juggle_moonglass",
	"chesspiece_emperor_penguin_juggle_sketch",
	"chesspiece_emperor_penguin_juggle_stone",
	"chesspiece_emperor_penguin_magestic",
	"chesspiece_emperor_penguin_magestic_moonglass",
	"chesspiece_emperor_penguin_magestic_sketch",
	"chesspiece_emperor_penguin_magestic_stone",
	"chesspiece_emperor_penguin_spin",
	"chesspiece_emperor_penguin_spin_moonglass",
	"chesspiece_emperor_penguin_spin_sketch",
	"chesspiece_emperor_penguin_spin_stone",
	"compass_polar",
	"dryicecream",
	"dug_grass_polar",
	"emperor_egg",
	"emperor_penguinhat",
	"filet_o_flea",
	"flower_polarhat",
	"frostwalkeramulet",
	"hermitcrabtea_petals_polar",
	"iceburrito",
	"icelettuce",
	"icelettuce_oversized",
	"icelettuce_oversized_rotten",
	"icelettuce_oversized_waxed",
	"icelettuce_seeds",
	"iciclestaff",
	"koalefried_trunk_summer",
	"koalefried_trunk_winter",
	"moose_polar_antler",
	"oceanfish_medium_polar1_inv",
	"petals_polar",
	"petals_polar_dried",
	"pocketwatch_polar",
	"polar_brazier_item",
	"polar_dryice",
	"polar_spear",
	"polaramulet",
	"polarbear_material",
	"polarbear_rug",
	"polarbearfur",
	"polarbearhat",
	"polarbearhat_red",
	"polarbearhouse",
	"polarcrablegs",
	"polarcrownhat",
	"polarflea",
	"polarflea_sack",
	"polarfleaeggsack",
	"polarglobe",
	"polarheadstick",
	"oceanfish_in_ice",
	"polarice_plow_item",
	"polaricepack",
	"polaricestaff",
	"polarmoosehat",
	"polarsnow_material",
	"polartrinket_1",
	"polartrinket_2",
	"polarwargstooth",
	"tower_polar_flag_item",
	"trap_polarteeth",
	"trial_all_out_rumble",
	"trial_endurence_fight",
	"trial_fist_fight",
	"turf_polar_caves",
	"turf_polar_dryice",
	"turf_polar_grass",
	"wall_polar_item",
	"walrus_bagpipe",
	"walrus_beartrap",
	"winter_ornament_boss_emperor_penguin",
	"winter_ornament_boss_polarflea",
	"winter_ornament_polar_icicle_blue",
	"winter_ornament_polar_icicle_white",
	"winters_fists",
	"wx78module_naughty",
	
	"ms_antler_tree_stick_holly",
	"ms_bushhat_polar",
	"ms_dragonflychest_polarice",
	"ms_glasscutter_polar",
	"ms_goldenaxe_polar",
	"ms_goldenpickaxe_polar",
	"ms_goldenshovel_polar",
	"ms_minerhat_boreal",
	"ms_polarbear_rug_red",
	"ms_polarheadstick_merm",
	"ms_polarheadstick_pig",
	"ms_polarheadstick_walrus",
	"ms_polarheadstick_wildbore",
	"ms_treasurechest_polarice",
	"ms_polarmoosehat_white",
	"ms_treasurechest_polarice",
}

for i, v in ipairs(ITEMS) do
	RegisterInventoryItemAtlas(GLOBAL.resolvefilepath("images/polarimages.xml"), v..".tex")
end

--	Audio Remaps

local SoundRemap = {
	{sound = "dontstarve/creatures/matusk/attack", 			remap = "polarsounds/walrus/matusk_attack"},
	{sound = "dontstarve/creatures/matusk/death", 			remap = "polarsounds/walrus/matusk_death"},
	{sound = "dontstarve/creatures/matusk/hit", 			remap = "polarsounds/walrus/matusk_hit"},
	{sound = "dontstarve/creatures/matusk/laugh", 			remap = "polarsounds/walrus/matusk_laugh"},
	{sound = "dontstarve/creatures/matusk/sleep", 			remap = "polarsounds/walrus/matusk_sleep"},
	{sound = "dontstarve/creatures/matusk/taunt", 			remap = "polarsounds/walrus/matusk_taunt"},
}

for i, v in ipairs(SoundRemap) do
	RemapSoundEvent(v.sound, v.remap)
end

--	Scrapbook Stuff

local scrapbook_prefabs = require("scrapbook_prefabs")
local scrapbookdata = require("screens/redux/scrapbookdata")

POLARAMULET_PARTS = GLOBAL.rawget(GLOBAL, "POLARAMULET_PARTS") or {}

local SCRAPBOOK_POLAR = require("scrapbook_polar")

for k, v in pairs(SCRAPBOOK_POLAR) do
	if not (v.type == "item" or v.type == "food") then
		RegisterScrapbookIconAtlas(GLOBAL.resolvefilepath("images/scrapbook_polar.xml"), v.tex)
	end
	
	if v.subcat == "ornament" then
		local sym = string.gsub(k, "^winter_ornament_", "")
		POLARAMULET_PARTS[k] = {build = v.build, ornament = true, symbol = sym}
	end
	
	scrapbook_prefabs[k] = true
	scrapbookdata[k] = v
end