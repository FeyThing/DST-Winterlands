local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local pillar_prefabs = {
	archive_pillar = {
		loottable = {
			moonrocknugget = 4,
			thulecite_pieces = 10,
			rocks = 68,
			flint = 10,
			nitre = 4,
			goldnugget = 4,
			papyrus = 4,
		},
		cooldown = TUNING.PILLARS_SHAKE_DROP_ITEMS_COOLDOWN_LONG,
		nocaveinboulder = true,
	},
	pillar_algae = {
		loottable = {
			cutlichen = 10,
			wormlight_lesser = 2,
			rocks = 73.33,
			flint = 10,
			nitre = 4,
			goldnugget = 2,
			rabbit = 0.67,
			mole = 0.67,
			silk = 2,
			spidereggsack = 0.67,
		},
		nocaveinboulder = true,
	},
	pillar_atrium = {
		loottable = {
			nightmarefuel = 16,
			thulecite_pieces = 10,
			rocks = 58,
			flint = 10,
			nitre = 2,
			goldnugget = 4,
		},
		nocaveinboulder = true,
	},
	pillar_cave = {
		loottable = {
			boneshard = 4,
			rocks = 74.67,
			flint = 10,
			nitre = 4,
			goldnugget = 2,
			rabbit = 0.67,
			mole = 0.67,
			silk = 2,
			spidereggsack = 0.67,
		},
	},
	pillar_cave_flintless = {
		loottable = {
			rocks = 97.31,
			marble = 2,
			trinket_26 = 0.67,
			rabbit = 0.01,
			mole = 0.01,
		},
	},
	pillar_cave_rock = {
		loottable = {
			lightbulb = 10,
			rocks = 76.67,
			flint = 10,
			nitre = 2,
			goldnugget = 0.67,
			rabbit = 0.33,
			mole = 0.33,
		},
	},
	pillar_ruins = {
		loottable = {
			cutlichen = 10,
			cutstone = 10,
			rocks = 59.38,
			flint = 10,
			nitre = 4,
			goldnugget = 2,
			redgem = 0.67,
			bluegem = 0.67,
			purplegem = 0.20,
			yellowgem = 0.10,
			greengem = 0.02,
			orangegem = 0.10,
			silk = 2,
			spidereggsack = 0.67,
		},
		nocaveinboulder = true,
	},
	vault_pillar = {
		loottable = {
			moonrocknugget = 4,
			thulecite_pieces = 10,
			rocks = 70,
			flint = 10,
			nitre = 4,
			goldnugget = 2,
		},
		nocaveinboulder = true,
	},
}

local function OnWorked(inst, worker, workleft, numworks)
	if not (worker and worker:HasTag("epic")) and inst.components.pillarlootdropper then -- Just avoiding more loot when AG rush into pillars
		inst.components.pillarlootdropper:LootDebris(worker)
	end
	
	if inst.SoundEmitter then
		inst.SoundEmitter:PlaySound("polarsounds/pillarquakes/miniquake")
	end
	
	ShakeAllCameras(CAMERASHAKE.FULL, 1.25, 0.03, 0.5, inst, 6)
end

local function AlwaysRecoil(inst, worker, tool, numworks)
	return true, numworks
end

local function IsLowPriorityAction(act)
	return act == nil or act.action ~= ACTIONS.MINE
end

for prefab, data in pairs(pillar_prefabs) do
	local OldCanMouseThrough
	local function CanMouseThrough(inst, ...)
		if ThePlayer and ThePlayer.components.playeractionpicker then
			local lmb, rmb = ThePlayer.components.playeractionpicker:DoGetMouseActions(inst:GetPosition(), inst)
			
			if IsLowPriorityAction(rmb) and IsLowPriorityAction(lmb) then
				return true, true
			end
		end
		
		if OldCanMouseThrough then
			return OldCanMouseThrough(inst, ...)
		end
	end
	
	ENV.AddPrefabPostInit(prefab, function(inst)
		if inst.SoundEmitter == nil then
			inst.entity:AddSoundEmitter()
		end
		
		inst:RemoveTag("NOCLICK") -- Shouldn't be there, but just in case
		
		inst.CanMouseThrough = CanMouseThrough
		
		local scale = math.random() > 0.5 and 1 or -1
		inst.AnimState:SetScale(scale, 1)
		
		if not TheWorld.ismastersim then
			return
		end
		
		inst:AddComponent("pillarlootdropper")
		inst.components.pillarlootdropper:SetLoot(data.loottable)
		inst.components.pillarlootdropper:SetLootAmount(data.minloot or 3, data.maxloot or 5)
		inst.components.pillarlootdropper:SetCooldown(data.cooldown or TUNING.PILLARS_SHAKE_DROP_ITEMS_COOLDOWN)
		inst.components.pillarlootdropper.nocaveinboulder = data.nocaveinboulder
		
		if inst.components.timer == nil then
			inst:AddComponent("timer")
		end
		
		if inst.components.workable == nil then
			inst:AddComponent("workable")
			inst.components.workable:SetWorkAction(ACTIONS.MINE)
			inst.components.workable:SetOnWorkCallback(OnWorked)
			inst.components.workable:SetShouldRecoilFn(AlwaysRecoil)
		end
	end)
end