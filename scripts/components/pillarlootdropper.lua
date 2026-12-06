-- Lightweight (and cleaner...) copy of quaker behaviors for pillar mining

local DEFAULT_LOOT = {
	rocks = 1,
}

local SMASHABLE_TAGS = {"_combat", "quakedebris", "smashable"}
local SMASHABLE_NOT_TAGS = {"INLIMBO", "irreplaceable", "outofreach", "playerghost", "quakeimmune"}

local HEAVY_WORK_ACTIONS = {
	CHOP = true,
	DIG = true,
	HAMMER = true,
	MINE = true,
}

local HEAVY_SMASHABLE_TAGS = {"_combat", "_inventoryitem", "quakedebris", "NPC_workable", "smashable"}

for k in pairs(HEAVY_WORK_ACTIONS) do
	table.insert(HEAVY_SMASHABLE_TAGS, k.."_workable")
end

local HEAVY_SMASHABLE_NOT_TAGS = {"INLIMBO", "caveindebris", "irreplaceable", "outofreach", "playerghost"}

local FALL_DAMAGE = 20
local FALL_DAMAGE_HEAVY = 30

local PillarLootDropper = Class(function(self, inst)
	self.inst = inst
	
	self.islooting = false
	self.loot = DEFAULT_LOOT
	self.cooldown = TUNING.PILLARS_SHAKE_DROP_ITEMS_COOLDOWN
	self.minloot = 3
	self.maxloot = 5
	
	self.densityradius = 5
	self.fallheight = 35
	self.fallperiod = 0.35
	self.fallduration = 3
	self.smashchance = 0.5
	self.spawnradius = 12
end)

function PillarLootDropper:OnRemoveFromEntity()
	self:Cancel()
end

function PillarLootDropper:SetLoot(loots)
	self.loot = loots
end

function PillarLootDropper:SetLootAmount(minloot, maxloot)
	self.minloot = minloot or self.minloot
	self.maxloot = maxloot or self.maxloot
end

function PillarLootDropper:SetCooldown(cooldown)
	self.cooldown = cooldown or self.cooldown
end

function PillarLootDropper:GetRandomLoot(worker, override_prefab)
	local prefab = weighted_random_choice(self.loot)
	
	if not self.nocaveinboulder and TheWorld.components.riftspawner and TheWorld.components.riftspawner:IsShadowPortalActive()
		and TryLuckRoll(worker, TUNING.RIFT_SHADOW1_QUAKER_ODDS, LuckFormulas.ShadowRiftQuaker) then
		
		return "cavein_boulder", 0
	end
	
	return prefab
end

local function BreakDebris(debris)
	if not (debris and debris:IsValid()) then
		return
	end
	
	local x, y, z = debris.Transform:GetWorldPosition()
	local fx = SpawnPrefab("ground_chunks_breaking")
	
	if fx then
		fx.Transform:SetPosition(x, 0, z)
	end
	
	debris:Remove()
end

local function UpdateShadowSize(shadow, height)
	local scale = Lerp(0.5, 1.5, math.clamp(height / 35, 0, 1))
	
	shadow.Transform:SetScale(scale, scale, scale)
end

local function IsCreatureDebris(inst)
	return inst.components.combat and inst.components.health
end

local function TogglePickableDebris(debris, pickable)
	if debris.components.inventoryitem then
		debris.components.inventoryitem.canbepickedup = pickable
	end
end

local function FinishFalling(debris)
	if debris.updatetask then
		debris.updatetask:Cancel()
		debris.updatetask = nil
	end
	
	if debris.shadow and debris.shadow:IsValid() then
		debris.shadow:Remove()
	end
	
	debris.shadow = nil
	debris.persists = true
	debris.entity:SetCanSleep(true)
	
	TogglePickableDebris(debris, true)
	
	debris:PushEvent("stopfalling")
end

function PillarLootDropper:CanHurtTarget(debris, target)
	return target:IsValid() and (debris:HasTag("quakedebris") or IsCreatureDebris(debris)) -- Weak filter for items that shouldn't hurt on landing (like silk, papyrus...)
		and (not target:HasAnyTag("epic", "structure", "wall") or debris:HasTag("heavy"))
end

local function SmashEntities(debris, x, z, self)
	local isheavy = debris:HasTag("heavy")
	
	local smash_tags = isheavy and HEAVY_SMASHABLE_TAGS or SMASHABLE_TAGS
	local smash_not_tags = isheavy and HEAVY_SMASHABLE_NOT_TAGS or SMASHABLE_NOT_TAGS
	
	local ents = TheSim:FindEntities(x, 0, z, 2, nil, smash_not_tags, smash_tags)
	local softbounce = false
	
	for i, v in ipairs(ents) do
		if v ~= debris then
			softbounce = true
			
			if v:HasTag("quakedebris") then
				BreakDebris(v)
			elseif isheavy then
				if v.components.workable then
					if v.sg == nil or not v.sg:HasStateTag("busy") then
						local action = v.components.workable:GetWorkAction()
						
						if (action == nil and v:HasTag("NPC_workable")) or (action and HEAVY_WORK_ACTIONS[action.id]) then
							if action ~= ACTIONS.DIG or (v.components.childspawner == nil and v.components.spawner == nil) then
								v.components.workable:Destroy(debris)
							end
						end
					end
				elseif v.components.combat then
					v.components.combat:GetAttacked(debris, FALL_DAMAGE_HEAVY, nil)
				elseif v.components.inventoryitem then
					DeactivateInventoryItemBeforeLaunch(v)
					
					Launch(v, debris, TUNING.LAUNCH_SPEED_SMALL)
				end
			elseif v.components.combat and self:CanHurtTarget(debris, v) and not (v:HasTag("epic") or v:HasTag("wall")) then
				v.components.combat:GetAttacked(debris, FALL_DAMAGE, nil)
			end
		end
	end
	
	return softbounce
end

local DEBRIS_TAGS = {"quakedebris"}
local DEBRIS_NOT_TAGS = {"INLIMBO"}

local function GroundDetectionUpdate(debris, self, override_density)
	if not (debris and debris:IsValid()) then
		return
	end
	
	local x, y, z = debris.Transform:GetWorldPosition()
	
	if y <= 0.2 then
		if not debris:IsOnValidGround() then
			debris:PushEvent("detachchild")
			debris:Remove()
			
			return
		end
		
		if TheWorld.Map:IsPointNearHole(Vector3(x, 0, z)) then
			if IsCreatureDebris(debris) then
				debris:PushEvent("detachchild")
				debris:Remove()
			else
				BreakDebris(debris)
			end
			
			return
		end
		
		local softbounce = SmashEntities(debris, x, z, self)
		debris.Physics:SetDamping(0.9)
		
		if softbounce then
			local speed = 3.2 + math.random()
			local angle = math.random() * TWOPI
			
			debris.Physics:SetMotorVel(0, 0, 0)
			debris.Physics:SetVel(speed * math.cos(angle), speed * 2.3, speed * math.sin(angle))
		end
		
		if debris.shadow then
			debris.shadow:Remove()
			debris.shadow = nil
		end
		if debris.updatetask then
			debris.updatetask:Cancel()
			debris.updatetask = nil
		end
		
		local density = debris._pillardenseradius or self.densityradius
		local cankeepdebris = density <= 0 or IsCreatureDebris(debris) or not debris:HasTag("quakedebris")
		local keepdebris = cankeepdebris or math.random() >= 0 or #TheSim:FindEntities(x, 0, z, density, nil, DEBRIS_TAGS, DEBRIS_NOT_TAGS) <= 1
		
		if keepdebris then
			FinishFalling(debris)
		elseif debris:GetTimeAlive() < 1.5 then
			debris:DoTaskInTime(softbounce and 0.4 or 0.6, BreakDebris)
		else
			BreakDebris(debris)
		end
	elseif debris:GetTimeAlive() < 3 then
		if y < 2 then
			debris.Physics:SetMotorVel(0, 0, 0)
		end
		
		UpdateShadowSize(debris.shadow, y)
	elseif debris:IsInLimbo() then
		FinishFalling(debris)
	elseif IsCreatureDebris(debris) then
		debris:PushEvent("detachchild")
		debris:Remove()
	else
		BreakDebris(debris)
	end
end

function PillarLootDropper:GetSpawnPoint(position, radius)
	local theta = math.random() * TWOPI
	local distance = 2 + math.random() * math.max(0, radius - 2)
	
	local offset = FindValidPositionByFan(theta, distance, 12, function(offset)
		local x = position.x + offset.x
		local z = position.z + offset.z
		
		local distsq = offset.x * offset.x + offset.z * offset.z
		
		return distsq >= 4 and TheWorld.Map:IsAboveGroundAtPoint(x, 0, z) and not TheWorld.Map:IsPointNearHole(Vector3(x, 0, z))
	end)
	
	if offset then
		return position + offset
	end
end

local function OnRemoveDebris(debris)
	if debris and debris.shadow then
		if debris.shadow:IsValid() then
			debris.shadow:Remove()
		end
		
		debris.shadow = nil
	end
end

function PillarLootDropper:SpawnDebris(pos, worker, override_prefab)
	local prefab, override_density = self:GetRandomLoot(worker, override_prefab)
	if prefab == nil then
		return nil
	end
	
	local debris = SpawnPrefab(prefab)
	if debris == nil then
		return nil
	end
	
	debris.entity:SetCanSleep(false)
	debris.persists = false
	
	if IsCreatureDebris(debris) and debris.sg then
		debris.sg:GoToState("fall")
	end
	
	if debris.components.inventoryitem and debris.components.inventoryitem.canbepickedup then
		TogglePickableDebris(debris, false)
	end
	
	debris.Physics:Teleport(pos.x, self.fallheight, pos.z)
	debris.Transform:SetRotation(math.random() * 360)
	
	local shadow = SpawnPrefab("warningshadow")
	debris.shadow = shadow
	
	shadow.Transform:SetPosition(pos.x, 0, pos.z)
	
	shadow:ListenForEvent("onremove", OnRemoveDebris, debris)
	
	UpdateShadowSize(shadow, self.fallheight)
	
	debris._pillardenseradius = self.densityradius
	debris.updatetask = debris:DoPeriodicTask(FRAMES, GroundDetectionUpdate, nil, self, override_density)
	
	debris:PushEvent("startfalling")
	
	return debris
end

function PillarLootDropper:LootDebris(worker, pos, amt, radius, ignore_cooldown, override_prefab)
	if self.islooting or (not ignore_cooldown and self.inst.components.timer and self.inst.components.timer:TimerExists("pillarlootdropper_cooldown")) then
		return false
	end
	
	self.islooting = true
	
	amt = amt or math.random(self.minloot, self.maxloot)
	pos = pos or self.inst:GetPosition()
	radius = radius or self.spawnradius
	
	for i = 1, amt do
		local delay = (i - 1) * self.fallperiod
		
		local task = self.inst:DoTaskInTime(delay, function()
			if not self.inst:IsValid() then
				return
			end
			
			local spawnpoint = self:GetSpawnPoint(pos, radius)
			
			if spawnpoint then
				self:SpawnDebris(spawnpoint, worker, override_prefab)
			end
		end)
	end
	
	self.inst:DoTaskInTime(math.max(0, amt - 1) * self.fallperiod + self.fallduration, function()
		self.islooting = false
	end)
	
	if self.inst.components.timer then
		if self.inst.components.timer:TimerExists("pillarlootdropper_cooldown") then
			self.inst.components.timer:SetTimeLeft("pillarlootdropper_cooldown", self.cooldown)
		else
			self.inst.components.timer:StartTimer("pillarlootdropper_cooldown", self.cooldown)
		end
	end
	
	return true
end

function PillarLootDropper:IsActive()
	return self.islooting
end

return PillarLootDropper