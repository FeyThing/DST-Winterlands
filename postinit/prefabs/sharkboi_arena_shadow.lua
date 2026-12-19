local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local OldWorkMultiplierFn
local function WorkMultiplierFn(inst, worker, numworks, ...)
	if worker and worker:HasTag("polariceplow") then
		return 1
	end
	
	return OldWorkMultiplierFn and OldWorkMultiplierFn(inst, worker, numworks, ...) or 1
end

local function OnPolarFreeze(inst, forming)
	if not forming then
		inst:Remove()
	end
end

ENV.AddPrefabPostInit("sharkboi_arena_shadow", function(inst)
	inst:AddTag("polariceplow_workable")
	
	if not TheWorld.ismastersim then
		return
	end
	
	inst.polariceplow_harvestable_ice = 0
	
	if inst.components.workable then
		if OldWorkMultiplierFn == nil then
			OldWorkMultiplierFn = inst.components.workable.workmultiplierfn
		end
		
		inst.components.workable:SetWorkMultiplierFn(WorkMultiplierFn)
	end
	
	inst.OnPolarFreeze = OnPolarFreeze
end)