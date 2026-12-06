local assets = {
	Asset("ANIM", "anim/pillar_icecave.zip"),
	Asset("SCRIPT", "scripts/prefabs/polarcaveshadow.lua"),
}

local assets_small = {
	Asset("ANIM", "anim/pillar_ice_med.zip"),
}

local PILLAR_LOOTDROPPER_LOOT = {
	bluegem = 0.5,
	bluegem_shards = 4.25,
	ice = 95.25,
}

local function GetPolarMistScale(inst)
	return math.random(6, 8)
end

local function OnSave(inst, data)
	data.spawned_icicles = inst.spawned_icicles
end

local function OnLoad(inst, data)
	if data then
		inst.spawned_icicles = data.spawned_icicles
	end
end

local FLOORING_OVERHANG_RAD = 2
local ICICLE_AVOID_TAGS = {"bigicicle", "antlion_sinkhole_blocker", "birdblocker", "HAMMER_workable", "boulder", "teleporter", "structure", "wall", "icicleimmune", "character"}

local function CanSpawnIcicleAtPoint(pt)
	local tile = TheWorld.Map:GetTileAtPoint(pt:Get())
	
	if GROUND_FLOORING[tile] then
		return false
	end
	
	local rad = math.ceil(TILE_SCALE / FLOORING_OVERHANG_RAD)
	for x = -rad, rad do
		for z = -rad, rad do
			tile = TheWorld.Map:GetTileAtPoint(pt.x + x, pt.y, pt.z + z)
			
			if GROUND_FLOORING[tile] then
				return false
			end
		end
	end
	
	return not TheWorld.Map:IsPointNearHole(pt) and #TheSim:FindEntities(pt.x, pt.y, pt.z, TILE_SCALE * 2 + 1, nil, nil, ICICLE_AVOID_TAGS) == 0
end

local function GetSpawnPoint(inst)
	local pt = inst:GetPosition()
	local offset
	local range = 4
	
	while offset == nil and range < TUNING.SHADE_POLAR_RANGE do
		offset = FindWalkableOffset(pt, math.random() * TWOPI, range, 6, true, false, inst.CanSpawnIcicleAtPoint)
		range = range + 2
	end
	
	if offset then
		return pt + offset
	end
end

local function OnInit(inst)
	if not inst.spawned_icicles then
		for i = 1, TUNING.POLAR_MAX_ICICLES do
			local spawnpoint = inst.components.periodicspawner and inst.components.periodicspawner.getspawnpointfn(inst)
			
			if spawnpoint then
				local icicle = SpawnPrefab("polar_icicle")
				icicle.Transform:SetPosition(spawnpoint:Get())
				icicle.stage = math.random(3)
			end
		end
		
		inst.spawned_icicles = true
	end
end

local RAINPROTECT_TAGS = {"inspectable"}
local RAINPROTECT_NOT_TAGS = {"INLIMBO"}

local function DoRainProtection(inst)
	local x, y, z = inst.Transform:GetWorldPosition()
	local ents = TheSim:FindEntities(x, y, z, inst.rainprotect_rad, RAINPROTECT_TAGS, RAINPROTECT_NOT_TAGS)

	local oldtargets = inst.rainprotected
	local newtargets = {}
	
	for i, target in ipairs(ents) do
		if oldtargets[target] then
			oldtargets[target] = nil
		else
			if not target.components.rainimmunity then
				target:AddComponent("rainimmunity")
			end
			target.components.rainimmunity:AddSource(inst)
		end
		
		newtargets[target] = true
	end
	
	for target in pairs(oldtargets) do
		if target:IsValid() and target.components.rainimmunity then
			target.components.rainimmunity:RemoveSource(inst)
		end
	end
	
	inst.rainprotected = newtargets
end

local ICICLE_TAGS = {"bigicicle"}

local function DropNearbyIcicles(inst, pos)
	local icicles = TheSim:FindEntities(pos.x, pos.y, pos.z, TUNING.POLAR_ICICLE_LIGHTNING_BREAK_RANGE, ICICLE_TAGS)
	
	for i, icicle in ipairs(icicles) do
		local dist = math.sqrt(icicle:GetDistanceSqToPoint(pos.x, pos.y, pos.z))
		local break_time = 0.5 * (dist / 12)
		
		icicle:DoTaskInTime(break_time, function()
			if icicle:IsValid() and icicle.StartBreaking then
				icicle:StartBreaking()
			end
		end)
	end
end

local function OnLightningStrike(inst, pos)
	if inst.components.pillarlootdropper then
		inst.components.pillarlootdropper:LootDebris(nil, pos, nil, nil, true)
	end
	
	if inst.SoundEmitter then
		inst.SoundEmitter:PlaySound("polarsounds/pillarquakes/icequake")
	end
	
	inst:DropNearbyIcicles(pos)
	ShakeAllCameras(CAMERASHAKE.FULL, 1.25, 0.03, 0.5, inst, 6)
end

local function OnWorked(inst, worker, workleft, numworks)
	if not (worker and worker:HasTag("epic")) and inst.components.pillarlootdropper then
		inst.components.pillarlootdropper:LootDebris(worker)
	end
	
	if inst.SoundEmitter then
		inst.SoundEmitter:PlaySound("polarsounds/pillarquakes/icequake")
	end
	
	inst:DropNearbyIcicles(inst:GetPosition())
	ShakeAllCameras(CAMERASHAKE.FULL, 1.25, 0.03, 0.5, inst, 6)
end

local function AlwaysRecoil(inst, worker, tool, numworks)
	return true, numworks
end

local function IsLowPriorityAction(act)
	return act == nil or act.action ~= ACTIONS.MINE
end

local function CanMouseThrough(inst)
	if ThePlayer and ThePlayer.components.playeractionpicker then
		local lmb, rmb = ThePlayer.components.playeractionpicker:DoGetMouseActions(inst:GetPosition(), inst)
		
		return IsLowPriorityAction(rmb) and IsLowPriorityAction(lmb), true
	end
end

local function commonfn()
	local inst = CreateEntity()
	
	inst.entity:AddTransform()
	inst.entity:AddAnimState()
	inst.entity:AddMiniMapEntity()
	inst.entity:AddSoundEmitter()
	inst.entity:AddNetwork()
	
	MakeObstaclePhysics(inst, 2.5)
	
	inst:AddTag("antlion_sinkhole_blocker")
	inst:AddTag("birdblocker")
	inst:AddTag("frozen")
	
	local scale = math.random() > 0.5 and 1 or -1
	inst.AnimState:SetScale(scale, 1)
	
	return inst
end

local function shadefn()
	local inst = commonfn()
	
	inst.AnimState:SetBank("pillar_icecave")
	inst.AnimState:SetBuild("pillar_icecave")
	inst.AnimState:PlayAnimation("idle")
	
	inst:AddTag("blizzardprotection")
	inst:AddTag("icecaveshelter")
	
	inst.CanMouseThrough = CanMouseThrough
	
	inst.MiniMapEntity:SetIcon("pillar_polarcave.png")
	
	inst.blizzardprotect_rad = TUNING.SHADE_POLAR_RANGE + 4
	inst.rainprotect_rad = TUNING.SHADE_POLAR_RANGE
	
	if not TheNet:IsDedicated() then
		inst:AddComponent("distancefade")
		inst.components.distancefade:Setup(TUNING.SHADE_POLAR_RANGE, TUNING.SHADE_POLAR_RANGE * 2)
		
		inst:AddComponent("polarcaveshade")
	end
	
	inst:AddComponent("polarmistemitter")
	inst.components.polarmistemitter.lifetime = TUNING.POLAR_MIST_LIFETIME * 2
	inst.components.polarmistemitter.maxmist = 16
	inst.components.polarmistemitter.rate = 0.2
	inst.components.polarmistemitter.scale = GetPolarMistScale
	inst.components.polarmistemitter.speed = 0.6
	
	inst.entity:SetPristine()
	
	if not TheWorld.ismastersim then
		return inst
	end
	
	inst.rainprotected = {}
	
	inst:AddComponent("pillarlootdropper")
	inst.components.pillarlootdropper:SetLoot(PILLAR_LOOTDROPPER_LOOT)
	
	inst:AddComponent("periodicspawner")
	inst.components.periodicspawner:SetRandomTimes(TUNING.POLAR_ICICLE_SPAWNTIME, 0)
	inst.components.periodicspawner:SetPrefab("polar_icicle")
	inst.components.periodicspawner:SetDensityInRange(TUNING.POLAR_MAX_ICICLES, TUNING.SHADE_POLAR_RANGE)
	inst.components.periodicspawner:SetGetSpawnPointFn(GetSpawnPoint)
	inst.components.periodicspawner:SetOnlySpawnOffscreen(true)
	inst.components.periodicspawner:Start()
	
	inst.components.polarmistemitter:SetEnabled(true)

	inst:AddComponent("lightningblocker")
	inst.components.lightningblocker:SetBlockRange(TUNING.SHADE_POLAR_RANGE)
	inst.components.lightningblocker:SetOnLightningStrike(OnLightningStrike)
	
	inst:AddComponent("timer")
	
	inst:AddComponent("workable")
	inst.components.workable:SetWorkAction(ACTIONS.MINE)
	inst.components.workable:SetOnWorkCallback(OnWorked)
	inst.components.workable:SetShouldRecoilFn(AlwaysRecoil)
	
	inst.CanSpawnIcicleAtPoint = CanSpawnIcicleAtPoint
	inst.DropNearbyIcicles = DropNearbyIcicles
	inst.DoRainProtection = DoRainProtection
	inst.OnSave = OnSave
	inst.OnLoad = OnLoad
	
	inst:DoTaskInTime(0, OnInit)
	
	inst._rainprottask = inst:DoPeriodicTask(0.25, inst.DoRainProtection)
	
	return inst
end

local function smallfn()
	local inst = commonfn()
	
	inst.AnimState:SetBank("pillar_ice_med")
	inst.AnimState:SetBuild("pillar_ice_med")
	inst.AnimState:PlayAnimation("idle")
	
	--inst.MiniMapEntity:SetIcon("iceboulder.png")
	
	inst:AddTag("NOCLICK")
	
	inst.entity:SetPristine()
	
	return inst
end

return Prefab("pillar_polarcave", shadefn, assets),
	Prefab("pillar_polar", smallfn, assets_small)