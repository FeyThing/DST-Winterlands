local assets = {
	Asset("ANIM", "anim/polarice_plow.zip"),
}

local prefabs = {
	"polarice_plow",
	"polarice_plow_item_placer",
}

local PLOW_TARGET_TAGS = {"polariceplow_workable"}

local function OnHammered(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	
	local fx = SpawnPrefab("collapse_small")
	fx.Transform:SetPosition(x, y, z)
	
	if inst.deploy_item_save_record then
		local item = SpawnSaveRecord(inst.deploy_item_save_record)
		item._ice_harvested = inst._ice_harvested
		
		item.Transform:SetPosition(x, y, z)
	end
	
	if inst.plow_target_fx then
		for i, v in ipairs(inst.plow_target_fx) do
			v:Remove()
		end
	end
	inst.plow_target_fx = nil
	
	inst:Remove()
end

local function item_foldup_finished(inst)
	inst:RemoveEventCallback("animqueueover", item_foldup_finished)
	inst.AnimState:PlayAnimation("idle_packed")
	
	inst.components.inventoryitem.canbepickedup = true
end

local function Finished(inst, force_fx)
	local x, y, z = inst.Transform:GetWorldPosition()
	
	if inst.plow_target then
		inst.SoundEmitter:PlaySound("dontstarve_DLC001/common/iceboulder_smash")
		if inst.plow_target:IsValid() and inst.plow_target.DoPolarIcePlow then
			inst.plow_target:DoPolarIcePlow(inst)
		end
	end
	if inst.plow_target_fx then
		for i, v in ipairs(inst.plow_target_fx) do
			v:Remove()
		end
	end
	inst.plow_target_fx = nil
	
	if inst.deploy_item_save_record then
		local item = SpawnSaveRecord(inst.deploy_item_save_record)
		item._ice_harvested = inst._ice_harvested
		
		item.Transform:SetPosition(x, y, z)
		item.components.inventoryitem.canbepickedup = false
		
		item.AnimState:PlayAnimation("collapse", false)
		item:ListenForEvent("animover", item_foldup_finished)
		
		item.SoundEmitter:PlaySound("polarsounds/plow/drill_pst")
		
		SpawnPrefab("ice_splash").Transform:SetPosition(x, y, z)
		item.SoundEmitter:PlaySound("farming/common/farm/plow/dirt_puff")
	else
		SpawnPrefab("collapse_small").Transform:SetPosition(x, y, z)
	end
	
	inst:PushEvent("finishplowing")
	inst:Remove()
end

local function OnTerraform(inst, pt, old_tile_type, old_tile_turf_prefab)
	Finished(inst)
end

local function DoDrilling(inst)
	inst:RemoveEventCallback("animover", DoDrilling)

	inst.AnimState:PlayAnimation("drill_loop", true)
	inst.SoundEmitter:PlaySound("polarsounds/plow/LP", "loop")
	
	local fx_time = 0
	if not inst.components.timer:TimerExists("drilling") then
		inst.components.timer:StartTimer("drilling", TUNING.POLARICE_PLOW_DRILLING_DURATION)
	else
		fx_time = TUNING.POLARICE_PLOW_DRILLING_DURATION - inst.components.timer:GetTimeLeft("drilling")
	end
	
	if not inst.plow_target then
		local pt = inst:GetPosition()
		TheWorld:PushEvent("ms_starticefishingsurprise", {pt = pt, plow = inst})
	end
	
	inst:DoTaskInTime(0, inst.BreakIce)
	inst:DoTaskInTime(2, inst.BreakIce)
	inst:DoTaskInTime(4, inst.BreakIce)
end

local function TimerDone(inst, data)
	if data ~= nil and data.name == "drilling" then
		Finished(inst)
	end
end

local function StartUp(inst)
	inst.AnimState:PlayAnimation("drill_pre")
	inst.SoundEmitter:PlaySound("polarsounds/plow/drill_pre")
	inst:ListenForEvent("animover", DoDrilling)
	
	inst.startup_task = nil
end

local function DoBreakIce(inst, tx, ty, delay)
	local tile = TheWorld.Map:GetTile(tx, ty)
	local cx, cy, cz = TheWorld.Map:GetTileCenterPoint(tx, ty)
	
	if TheWorld.Map:IsDemoleishableIceAtPoint(cx, cy, cz, nil, {inst}) then
		if TheWorld.components.polarice_manager and tile == WORLD_TILES.POLAR_ICE then
			inst._ice_demolished = inst._ice_demolished + 1
			TheWorld.components.polarice_manager:StartDestroyingIceAtTile(tx, ty, TUNING.POLAR_ICEGEN_DEFAULT_HOLE_TIME - delay, delay)
			
			return true
		elseif TheWorld.components.oceanicemanager and tile == WORLD_TILES.OCEAN_ICE then
			inst._ice_demolished = inst._ice_demolished + 1
			TheWorld.components.oceanicemanager:QueueDestroyForIceAtPoint(cx, cy, cz, {destroytime = delay})
			
			return true
		end
	end
	
	return false
end

local function BreakIce(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	local tx, ty = TheWorld.Map:GetTileCoordsAtPoint(x, y, z)
	local step = inst.break_step or 1
	
	inst:BreakIceShadows()
	local plow_target = inst.plow_target
	
	if not plow_target and TheWorld.components.polarice_manager then
		inst._ice_demolished = 0
		
		if step == 1 then
			DoBreakIce(inst, tx, ty, 6)
		elseif step == 2 then
			DoBreakIce(inst, tx + 1, ty, 7 + math.random() * 0.5)
			DoBreakIce(inst, tx - 1, ty, 7 + math.random() * 0.5)
			DoBreakIce(inst, tx, ty + 1, 7 + math.random() * 0.5)
			DoBreakIce(inst, tx, ty - 1, 7 + math.random() * 0.5)
		elseif step == 3 then
			DoBreakIce(inst, tx + 1, ty + 1, 6 + math.random() * 0.5)
			DoBreakIce(inst, tx - 1, ty + 1, 6 + math.random() * 0.5)
			DoBreakIce(inst, tx + 1, ty - 1, 6 + math.random() * 0.5)
			DoBreakIce(inst, tx - 1, ty - 1, 6 + math.random() * 0.5)
		end
		
		inst._ice_harvested = (inst._ice_harvested or 0) + inst._ice_demolished
		if not inst._pushed_icesurprise then
			if inst._ice_demolished == 0 then
				TheWorld:DoTaskInTime(step < 3 and 6.5 or 7, function() TheWorld:PushEvent("ms_doicefishingsurprise", {plow = inst}) end)
				inst._pushed_icesurprise = true
			elseif step == 3 then
				TheWorld:DoTaskInTime(7.5, function() TheWorld:PushEvent("ms_doicefishingsurprise", {plow = inst}) end)
				inst._pushed_icesurprise = true
			end
		end
	elseif plow_target then
		inst._ice_harvested = (inst._ice_harvested or 0) + (plow_target.polariceplow_harvestable_ice or 2)
		
		if plow_target.StartPolarIcePlow then
			plow_target:StartPolarIcePlow(inst)
		end
	end
	
	inst.break_step = step + 1
end

local ICE_SHADOW_TAGS = {"polariceplow_workable"}
local ICE_SHADOW_NOT_TAGS = {"FX", "INLIMBO", "pond"}

local function BreakIceShadows(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	local ents = TheSim:FindEntities(x, y, z, TUNING.POLARICE_PLOW_ICE_SHADOWS_DIST, ICE_SHADOW_TAGS, ICE_SHADOW_NOT_TAGS)
	
	for i, v in ipairs(ents) do
		if v.components.workable then
			local vx, vy, vz = v.Transform:GetWorldPosition()
			local dx, dz = vx - x, vz - z
			
			local dist = math.sqrt(dx * dx + dz * dz)
			local delay = 0.5 + (dist / TUNING.POLARICE_PLOW_ICE_SHADOWS_DIST) * 1.5
			
			inst:DoTaskInTime(delay, function()
				if v:IsValid() and v.components.workable and v.components.workable:CanBeWorked() then
					v.components.workable:WorkedBy(inst, 1)
				end
			end)
		end
	end
end

local function OnSave(inst, data)
	data.deploy_item = inst.deploy_item_save_record
	data.hastarget = inst.plow_target ~= nil
end

local function OnLoadPostPass(inst, newents, data)
	if data then
		inst.deploy_item_save_record = data.deploy_item
		if data.hastarget then
			local target = GetClosestInstWithTag(PLOW_TARGET_TAGS, inst, 1)
			
			inst.plow_target = target
			target.polarice_plow = inst
		end
	end
	
	if inst.components.timer:TimerExists("drilling") then
		if inst.startup_task then
			inst.startup_task:Cancel()
			inst.startup_task = nil
		end
		
		DoDrilling(inst)
	end
end

local function main_fn()
	local inst = CreateEntity()
	
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()
	inst.entity:AddSoundEmitter()
	
	inst:SetDeploySmartRadius(1)
	MakeObstaclePhysics(inst, 0.5)
	
	inst.AnimState:SetRayTestOnBB(true)
	inst.AnimState:SetBank("polarice_plow")
	inst.AnimState:SetBuild("polarice_plow")
	
	inst:AddTag("polariceplow")
	inst:AddTag("scarytoprey")
	inst:AddTag("walkableperipheral")
	
	inst.entity:SetPristine()
	
	if not TheWorld.ismastersim then
		return inst
	end
	
	inst:AddComponent("inspectable")
	
	inst:AddComponent("terraformer")
	inst.components.terraformer.onterraformfn = OnTerraform
	
	inst:AddComponent("timer")
	
	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
	inst.components.workable:SetWorkLeft(1)
	inst.components.workable:SetOnFinishCallback(OnHammered)
	
	MakeMediumBurnable(inst, nil, nil, true)
	MakeLargePropagator(inst)
	
	inst.BreakIce = BreakIce
	inst.BreakIceShadows = BreakIceShadows
	inst.OnSave = OnSave
	inst.OnLoadPostPass = OnLoadPostPass
	
	inst.startup_task = inst:DoTaskInTime(0, StartUp)
	
	inst:ListenForEvent("timerdone", TimerDone)
	
	return inst
end

local function OnDeploy(inst, pt, deployer)
	local cx, cy, cz
	
	local targets = TheSim:FindEntities(pt.x, 0, pt.z, TUNING.POLARICE_PLOW_TARGET_DIST, PLOW_TARGET_TAGS)
	local target
	
	for i, v in ipairs(targets) do
		if not (v.polarice_plow and v.polarice_plow:IsValid()) and (v.PolarIcePlow_Valid == nil or v:PolarIcePlow_Valid(deployer, inst)) then
			cx, cy, cz = v.Transform:GetWorldPosition()
			target = v
			
			break
		end
	end
	
	if cz == nil then
		cx, cy, cz = TheWorld.Map:GetTileCenterPoint(pt:Get())
		local tx, ty = TheWorld.Map:GetTileCoordsAtPoint(cx, cy, cz)
		
		local valid = TheWorld.Map:IsDemoleishableIceAtPoint(cx, cy, cz)
		--[[local valid = TheWorld.Map:GetTile(tx, ty) == WORLD_TILES.POLAR_ICE
		if valid and #TheSim:FindEntities(cx, cy, cz, 12, nil, nil, ICE_PROTECT_TAGS) > 0 then
			valid = false
		end]]
		
		if valid then
			for dx = -1, 1 do
				for dy = -1, 1 do
					-- Can't break ice if we're on a short-lived temporary ice tile
					local is_ice, expiry, is_cracking = TheWorld.components.polarice_manager:GetTileState(tx + dx, ty + dy)
					local timeleft = expiry and GetTime() - expiry
					
					if is_cracking or (timeleft and timeleft <= TUNING.POLARICE_PLOW_TEMPORARY_TILE_MIN_DURATION) then
						valid = false
						break
					end
				end
			end
		end
		
		if not valid then
			if deployer then
				if deployer.components.inventory then
					deployer.components.inventory:GiveItem(inst, nil, pt)
				end
				if deployer.components.talker then
					deployer.components.talker:Say(GetString(deployer, "ANNOUNCE_POLARICE_PLOW_BAD"))
				end
			end
			
			return false
		end
	end
	
	if cz == nil then
		return false
	end
	
	local obj = SpawnPrefab("polarice_plow")
	obj.Transform:SetPosition(cx, cy, cz)
	
	if target then
		obj.plow_target = target
		target.polarice_plow = obj
	end
	
	inst.components.finiteuses:Use(1 * (target and (target.polariceplow_usemult or TUNING.POLARICE_PLOW_TARGET_USE_MULT) or 1))
	
	if inst:IsValid() then
		obj.deploy_item_save_record = inst:GetSaveRecord()
		inst:Remove()
	end
end

local function OnPickup(inst, owner)
	if inst._ice_harvested and inst._ice_harvested > 0 and owner and owner.components.inventory then
		local ice = SpawnPrefab("ice")
		if ice.components.stackable then
			ice.components.stackable:SetStackSize(inst._ice_harvested)
		end
		
		owner.components.inventory:GiveItem(ice, nil, inst:GetPosition())
		inst._ice_harvested = nil
	end
end

local function can_plow_tile(inst, pt, mouseover, deployer)
	local targets = TheSim:FindEntities(pt.x, 0, pt.z, TUNING.POLARICE_PLOW_TARGET_DIST, PLOW_TARGET_TAGS)
	
	for i, v in ipairs(targets) do
		if v.PolarIcePlow_Valid == nil or v:PolarIcePlow_Valid(deployer, inst) then
			return true
		end
	end
	
	local ents = TheWorld.Map:GetEntitiesOnTileAtPoint(pt.x, 0, pt.z)
	for i, ent in ipairs(ents) do
		if ent ~= inst and ent ~= deployer and (ent:HasTag("structure") or ent:HasTag("wall") or ent:HasTag("icecaveshelter")) then
			return false
		end
	end
	
	return TheWorld.Map:IsOceanIceAtPoint(pt.x, 0, pt.z)
end

local function item_fn()
	local inst = CreateEntity()
	
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddNetwork()
	inst.entity:AddSoundEmitter()
	
	MakeInventoryPhysics(inst)
	
	inst.AnimState:SetBank("polarice_plow")
	inst.AnimState:SetBuild("polarice_plow")
	inst.AnimState:PlayAnimation("idle_packed")
	
	inst:AddTag("usedeploystring")
	--inst:AddTag("tile_deploy")	< FARMING MUSIC AAAA
	inst:AddTag("walkableperipheral")
	
	MakeInventoryFloatable(inst, "small", 0.1, 0.8)
	
	inst._custom_candeploy_fn = can_plow_tile
	
	inst.entity:SetPristine()
	
	if not TheWorld.ismastersim then
		return inst
	end
	
	inst:AddComponent("deployable")
	inst.components.deployable:SetDeployMode(DEPLOYMODE.CUSTOM)
	inst.components.deployable.ondeploy = OnDeploy
	
	inst:AddComponent("finiteuses")
	inst.components.finiteuses:SetOnFinished(inst.Remove)
	inst.components.finiteuses:SetMaxUses(TUNING.POLARICE_PLOW_USES)
	inst.components.finiteuses:SetUses(TUNING.POLARICE_PLOW_USES)
	
	inst:AddComponent("inspectable")
	
	inst:AddComponent("inventoryitem")
	inst.components.inventoryitem:SetOnPutInInventoryFn(OnPickup)
	
	MakeHauntableLaunch(inst)
	MakeSmallBurnable(inst)
	MakeSmallPropagator(inst)
	
	return inst
end

--

local function placer_onupdatetransform(inst)
	local pos = inst:GetPosition()
	local cx, cy, cz = TheWorld.Map:GetTileCenterPoint(pos:Get())
	local targets = TheSim:FindEntities(pos.x, 0, pos.z, TUNING.POLARICE_PLOW_TARGET_DIST, PLOW_TARGET_TAGS)
	local oldtarget = inst._placer_plowtarget
	local target
	
	for i, v in ipairs(targets) do
		if v.PolarIcePlow_Valid == nil or v:PolarIcePlow_Valid(nil, inst) then
			target = v
			
			inst.Transform:SetPosition(target.Transform:GetWorldPosition())
			inst.outline.AnimState:SetMultColour(1, 1, 1, 0)
			
			if target.AnimState then
				target.AnimState:SetAddColour(0.25, 0.75, 0, 1)
			end
			inst._placer_plowtarget = target
			
			break
		end
	end
	
	if oldtarget and oldtarget ~= target and oldtarget.AnimState then
		oldtarget.AnimState:SetAddColour(0, 0, 0, 1)
	end
	if not target then
		inst.Transform:SetPosition(cx, cy, cz)
		inst.outline.AnimState:SetMultColour(1, 1, 1, 1)
	end
end

local function placer_override_build_point(inst)
	return inst:GetPosition()
end

local function OnRemoved(inst)
	local target = inst._placer_plowtarget
	
	if target and target.AnimState then
		target.AnimState:SetAddColour(0, 0, 0, 1)
	end
	
	inst._placer_plowtarget = nil
end

local function placer_fn()
	local inst = CreateEntity()
	
	inst:AddTag("CLASSIFIED")
	inst:AddTag("NOCLICK")
	inst:AddTag("placer")
	
	inst.entity:SetCanSleep(false)
	inst.persists = false
	
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	
	inst.AnimState:SetBank("polarice_plow")
	inst.AnimState:SetBuild("polarice_plow")
	inst.AnimState:PlayAnimation("idle_place")
	inst.AnimState:SetLightOverride(1)
	
	inst:AddComponent("placer")
	--inst.components.placer.snap_to_tile = true
	
	inst.components.placer.onupdatetransform = placer_onupdatetransform
	inst.components.placer.override_build_point_fn = placer_override_build_point
	
	inst.outline = SpawnPrefab("tile_outline")
	inst.outline.entity:SetParent(inst.entity)
	
	inst.components.placer:LinkEntity(inst.outline)
	
	inst:ListenForEvent("onremove", OnRemoved)
	
	return inst
end

return Prefab("polarice_plow", main_fn, assets),
	Prefab("polarice_plow_item", item_fn, assets, prefabs),
	Prefab("polarice_plow_item_placer", placer_fn)