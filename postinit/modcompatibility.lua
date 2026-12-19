local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local AddPrefabPostInit = ENV.AddPrefabPostInit
local AddClassPostConstruct = ENV.AddClassPostConstruct

--[[Island Adventures
	Added respective item/mob interactions in postinit files : hot_stuff, polar_walking...
	Added construction, equippable hats & player combat buff to Wildbore Head (stickheads postinit)
--]]

if rawget(_G, "IA_SW_CONFIG") then -- 	workshop-1467214795 	workshop-3435352667
	
end