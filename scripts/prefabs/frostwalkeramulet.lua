local assets = {
	Asset("ANIM", "anim/torso_frostwalker_amulet.zip"),
}

local ICE_FORMING_BLOCKER_TAGS = {"shadecanopy", "shadecanopysmall", "crabking", "boat"}

local function FormIceBridge(inst, owner)
	if TheWorld.components.polarice_manager == nil or owner == nil or not owner:IsValid() then
		return
	end
	
	local ox, oy = TheWorld.Map:GetTileCoordsAtPoint(owner.Transform:GetWorldPosition())
	
	for x = -1, 1 do
		for y = -1, 1 do
			local tx, ty = ox + x, oy + y
			if inst.components.fueled and TileGroupManager:IsOceanTile(TheWorld.Map:GetTile(tx, ty)) then
				inst.components.fueled:DoDelta(-TUNING.FROSTWALKERAMULET_FREEZE_TILE_USE)
			end
			
			TheWorld.components.polarice_manager:CreateIceAtTile(tx, ty, TUNING.FROSTWALKERAMULET_ICE_STAY_TIME, true)
		end
	end
end

local function OnEquip(inst, owner)
	local skin_build = inst:GetSkinBuild()
	if skin_build then
		owner:PushEvent("equipskinneditem", inst:GetSkinName())
		owner.AnimState:OverrideSymbol("swap_body", skin_build or "torso_frostwalker_amulet", "swap_amulet")
	else
		owner.AnimState:OverrideSymbol("swap_body", "torso_frostwalker_amulet", "swap_amulet")
	end
	
	if inst.icebrigde_task then
		inst.icebrigde_task:Cancel()
		inst.icebrigde_task = nil
	end
	inst.icebrigde_task = inst:DoPeriodicTask(0.25, function() inst:FormIceBridge(owner) end)
	
	inst.freezefn = function(owner, data)
		if data and data.attacker and data.attacker.components.freezable and ShouldProcOnAttackedOrBlocked(inst, owner, data) then
			data.attacker.components.freezable:AddColdness(TUNING.FROSTWALKERAMULET_COLDNESS)
			data.attacker.components.freezable:SpawnShatterFX()
			
			inst.components.fueled:DoDelta(TUNING.FROSTWALKERAMULET_FUEL_ON_ATTACKED * inst.components.fueled.maxfuel)
		end
	end
	inst:ListenForEvent("attacked", inst.freezefn, owner)
	
	if owner.components.slipperyfeet then
		owner.components.slipperyfeet:SetSlipperinessModifier(inst, TUNING.FROSTWALKERAMULET_SLIPPINESS)
	end
end

local function OnUnequip(inst, owner)
	local skin_build = inst:GetSkinBuild()
	if skin_build then
		owner:PushEvent("unequipskinneditem", inst:GetSkinName())
	end
	owner.AnimState:ClearOverrideSymbol("swap_body")
	
	if inst.icebrigde_task then
		inst.icebrigde_task:Cancel()
		inst.icebrigde_task = nil
	end
	
	inst:RemoveEventCallback("attacked", inst.freezefn, owner)
	
	if owner.components.slipperyfeet then
		owner.components.slipperyfeet:RemoveSlipperinessModifier(inst)
	end
end

local function OnEquipToModel(inst, owner, from_ground)
	-- Intentionally keeping the icebrigde_task going
	inst:RemoveEventCallback("attacked", inst.freezefn, owner)
end

local function OnEnabledSetBonus(inst)
	inst:AddTag("noslip")
	
	if inst._repairtask == nil then
		inst._repairtask = inst:DoPeriodicTask(TUNING.POLARGEM_EQUIPPABLE_REPAIR_RATE, function()
			local owner = inst.components.inventoryitem:GetGrandOwner()
			
			if owner and owner.components.temperature and inst.components.equippable and inst.components.equippable:IsEquipped() then
				local isfreezing = owner.components.temperature:GetCurrent() <= TUNING.POLARGEM_EQUIPPABLE_REPAIR_MIN_TEMPERATURE
				
				if isfreezing and inst.components.fueled then
					inst.components.fueled:SetPercent(math.min(1, inst.components.fueled:GetPercent() + TUNING.POLARGEM_EQUIPPABLE_REPAIR_PERCENT))
				end
			end
		end)
	end
	
	inst._upgraded = true
end

local function OnDisabledSetBonus(inst)
	inst:RemoveTag("noslip")
	
	if inst._repairtask then
		inst._repairtask:Cancel()
		inst._repairtask = nil
	end
	
	inst._upgraded = nil
end

local function OnLanded(inst)
	if TheWorld.components.polarice_manager == nil then
		return
	end
	
	if inst.landed_task then
		inst.landed_task:Cancel()
		inst.landed_task = nil
	end
	
	inst.landed_task = inst:DoPeriodicTask(0.25, function()
		local x, y, z = inst.Transform:GetWorldPosition()
		local tx, ty = TheWorld.Map:GetTileCoordsAtPoint(x, y, z)
		local cx, cy, cz = TheWorld.Map:GetTileCenterPoint(tx, ty)
		
		if next(TheSim:FindEntities(cx, cy, cz, 10, nil, nil, ICE_FORMING_BLOCKER_TAGS)) == nil then
			local tile = TheWorld.Map:GetTile(tx, ty)
			
			if TileGroupManager:IsOceanTile(tile) or tile == WORLD_TILES.POLAR_ICE then
				TheWorld.components.polarice_manager:CreateIceAtTile(tx, ty, TUNING.FROSTWALKERAMULET_ICE_STAY_TIME, true)
			end
		end
	end)
end

local function OnNoLongerLanded(inst)
	if inst.landed_task then
		inst.landed_task:Cancel()
		inst.landed_task = nil
	end
end

local function fn()
	local inst = CreateEntity()
	
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()
	inst.entity:AddSoundEmitter()
	
	MakeInventoryPhysics(inst)
	
	inst.AnimState:SetBank("torso_frostwalker_amulet")
	inst.AnimState:SetBuild("torso_frostwalker_amulet")
	inst.AnimState:PlayAnimation("idle")
	
	inst:AddTag("HASHEATER")
	inst:AddTag("frostwalkeramulet")
	
	inst.foleysound = "dontstarve/movement/foley/jewlery"
	
	MakeInventoryFloatable(inst, "med", nil, 0.6)
	
	inst.entity:SetPristine()
	
	if not TheWorld.ismastersim then
		return inst
	end
	
	inst:AddComponent("inspectable")
	
	inst:AddComponent("equippable")
	inst.components.equippable.equipslot = EQUIPSLOTS.BODY
	inst.components.equippable.dapperness = TUNING.DAPPERNESS_SMALL
	inst.components.equippable.is_magic_dapperness = true
	inst.components.equippable:SetOnEquip(OnEquip)
	inst.components.equippable:SetOnUnequip(OnUnequip)
	inst.components.equippable:SetOnEquipToModel(OnEquipToModel)
	
	inst:AddComponent("fueled")
	inst.components.fueled.fueltype = FUELTYPE.MAGIC
	inst.components.fueled:InitializeFuelLevel(TUNING.BLUEAMULET_FUEL)
	inst.components.fueled:SetDepletedFn(inst.Remove)
	inst.components.fueled:SetFirstPeriod(TUNING.TURNON_FUELED_CONSUMPTION, TUNING.TURNON_FULL_FUELED_CONSUMPTION)
	
	inst:AddComponent("heater")
	inst.components.heater:SetThermics(false, true)
	inst.components.heater.equippedheat = TUNING.BLUEGEM_COOLER
	inst.components.heater.equippedheataffectsinventory = true
	
	inst:AddComponent("inventoryitem")
	
	inst:AddComponent("setbonus")
	inst.components.setbonus:SetSetName(EQUIPMENTSETNAMES.POLARGEM)
	inst.components.setbonus:SetOnEnabledFn(OnEnabledSetBonus)
	inst.components.setbonus:SetOnDisabledFn(OnDisabledSetBonus)
	
	inst:AddComponent("shadowlevel")
	inst.components.shadowlevel:SetDefaultLevel(TUNING.AMULET_SHADOW_LEVEL)
	
	inst:ListenForEvent("on_landed", OnLanded)
	inst:ListenForEvent("on_no_longer_landed", OnNoLongerLanded)
	
	MakeHauntableLaunch(inst)
	
	inst.FormIceBridge = FormIceBridge
	
	return inst
end

return Prefab("frostwalkeramulet", fn, assets)