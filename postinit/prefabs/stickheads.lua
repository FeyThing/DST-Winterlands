local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local MOB_HEADS = {
	pighead = {newbank = "polar_pig_head", tags = {"pig", "pigtype"}},
	wildborehead = {newbank = "polar_wildbore_head", tags = {"pig", "pigtype"}},
	mermhead = {newbank = "polar_merm_head", tags = {"merm"}},
}

for prefab, data in pairs(MOB_HEADS) do
	local OldShouldAcceptItem
	local function ShouldAcceptItem(inst, item, doer, ...)
		if item.components.equippable and item.components.equippable.equipslot == EQUIPSLOTS.HEAD then
			return true
		end
		
		if OldShouldAcceptItem then
			return OldShouldAcceptItem(inst, item, doer, ...)
		end
		
		return false, "GENERIC"
	end
	
	local OldOnGetItem
	local function OnGetItem(inst, giver, item, ...)
		local equipslot = item.components.equippable.equipslot
		local current = inst.components.inventory:GetEquippedItem(equipslot)
		
		if current then
			inst.components.inventory:DropItem(current, true, true)
		end
		
		inst.components.inventory:Equip(item)
		
		if OldOnGetItem then
			return OldOnGetItem(inst, giver, item, ...)
		end
	end
	
	local OldOnBurnt
	local function OnBurnt(inst, ...)
		if inst.components.inventory ~= nil then
			inst.components.inventory:DropEverything()
		end
		if OldOnBurnt then
			OldOnBurnt(inst, ...)
		end
	end
	
	local OldOnWorked
	local function OnWorked(inst, ...)
		if not inst:HasTag("burnt") and inst.components.inventory then
			inst.components.inventory:DropEverything(true) -- DefaultBurntStructureFn doesn't loot inventory
		end
		
		if OldOnWorked then
			OldOnWorked(inst, ...)
		end
	end
	
	local OldOnSave
	local function OnSave(inst, data, ...)
		data.constructed = inst.constructed
		data.spawnedhat = inst.spawnedhat
		
		if OldOnSave then
			return OldOnSave(inst, data, ...)
		end
	end
	
	local OldOnLoad
	local function OnLoad(inst, data, ...)
		if OldOnLoad then
			OldOnLoad(inst, data, ...)
		end
		if data then
			if data.constructed then
				inst.constructed = true
			end
			if data.spawnedhat then
				inst.spawnedhat = true
			end
		end
	end
	
	local function OnEquipped(inst, data)
		if not inst.components.inventory.isloading then
			inst.SoundEmitter:PlaySound("stageplay_set/mannequin/swap")
		end
	end
	
	local function InitHat(inst)
		if not inst.spawnedhat and inst.components.inventory then
			local hatprefab
			
			if not inst.constructed then
				if IsSpecialEventActive(SPECIAL_EVENTS.WINTERS_FEAST) and math.random() < 0.25 then
					hatprefab = "winterhat"
				elseif IsSpecialEventActive(SPECIAL_EVENTS.HALLOWED_NIGHTS) and math.random() < 0.5 then
					hatprefab = "pumpkinhat"
				end
			end
			
			if hatprefab then
				local hat = SpawnPrefab(hatprefab)
				
				if hat.components.pumpkinhatcarvable and hat.SetFaceSymbols then
					local parts = {}
					
					local PumpkinHatCarvable = require("components/pumpkinhatcarvable")
					local num_vars = PumpkinHatCarvable.VARS_PER_TOOL
					local num_parts = #PumpkinHatCarvable.PARTS
					local num_tools = 3
					
					for i = 1, num_parts do
						table.insert(parts, math.random(num_vars * num_tools))
					end
					hat:SetFaceSymbols(unpack(parts))
				end
				
				if hat then
					inst.components.inventory:Equip(hat)
				end
			end
		end
		
		if inst.constructed and inst.flies and inst.flies:IsValid() then
			inst.flies:Hide()
		end
		
		inst.hattask = nil
		inst.spawnedhat = true
	end
	
	ENV.AddPrefabPostInit(prefab, function(inst)
		if data.newbank then
			inst.AnimState:SetBank(data.newbank)
		end
		
		if inst.SoundEmitter == nil then
			inst.entity:AddSoundEmitter()
		end
		
		inst:AddTag("canwearhat")
		inst:AddTag("equipmentmodel")
		inst:AddTag("mobhead_combat")
		
		inst.mobhead_combat_mods = {
			armormult = TUNING.MOBHEADS_COMBAT_ARMOR_MULT,
			damagemult = TUNING.MOBHEADS_COMBAT_DAMAGE_MULT,
			stacking = TUNING.MOBHEADS_COMBAT_BUFF_STACKING,
			tags = data.tags,
			not_tags = data.nottags,
		}
		
		if not TheWorld.ismastersim then
			return
		end
		
		if inst.components.inventory == nil then
			inst:AddComponent("inventory")
		end
		
		if inst.components.trader == nil then
			inst:AddComponent("trader")
		end
		
		if OldShouldAcceptItem == nil then
			OldShouldAcceptItem = inst.components.trader.abletoaccepttest
		end
		if OldOnGetItem == nil then
			OldOnGetItem = inst.components.trader.onaccept
		end
		
		inst.components.trader:SetAbleToAcceptTest(ShouldAcceptItem)
		inst.components.trader.onaccept = OnGetItem
		inst.components.trader.deleteitemonaccept = false
		inst.components.trader.acceptnontradable = true
		
		if inst.components.burnable then
			if OldOnBurnt == nil then
				OldOnBurnt = inst.components.burnable.onburnt
			end
			inst.components.burnable:SetOnBurntFn(OnBurnt)
		end
		
		if inst.components.workable then
			if OldOnWorked == nil then
				OldOnWorked = inst.components.workable.onwork
			end
			inst.components.workable:SetOnWorkCallback(OnWorked)
		end
		
		if not OldOnSave then
			OldOnSave = inst.OnSave
		end
		inst.OnSave = OnSave
		
		if not OldOnLoad then
			OldOnLoad = inst.OnLoad
		end
		inst.OnLoad = OnLoad
		
		inst.face_left = math.random() > 0.5
		local scale = inst.face_left and 1 or -1
		inst.AnimState:SetScale(scale, 1)
		
		inst:ListenForEvent("equip", OnEquipped)
		
		inst.hattask = inst:DoTaskInTime(0, InitHat)
	end)
end