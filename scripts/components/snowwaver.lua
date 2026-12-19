return Class(function(self, inst)
	self.inst = inst
	
	self.enabled = false
	self.enablers = {}
	
	self.lines = 40
	self.rows = 40
	self.spacing_x = TILE_SCALE / 2
	self.spacing_y = TILE_SCALE / 2
	
	self.waves_positions = {}
	self.last_tile = {}
	
	local _player = nil
	
	local batch_index = 1
	local batch_total = 0
	local BATCH_MAX_WAVES = 200
	
	local SNOWBLOCKER_TAGS = {"snowblocker", "fire", "HASHEATER"}
	local SNOWBLOCKER_NOT_TAGS = {"INLIMBO", "blueflame", "fx"}
	local SNOWBLOCKER_DIST = 10
	
	--
	
	local function OnSnowBlockRangeDirty(src, data)
		self.blocker_update = true
	end
	
	local function OnInPolar(inst, enable)
		self.in_polar = enable
		
		local gotenablers = not IsTableEmpty(self.enablers)
		if (self.in_polar or gotenablers) and not self.enabled then
			self:Enable(true)
		elseif not self.in_polar and self.enabled and not gotenablers then
			self:Enable(false)
		end
	end
	
	--
	
	local function GetWaveKey(x, z, spacing_x, spacing_y)
		local gx = math.floor(x / spacing_x + 0.5)
		local gz = math.floor(z / spacing_y + 0.5)
		
		return gx * 100000 + gz
	end
	
	local function QueryBlockerCache(cx, cz, half_x, half_z, range_mod)
		local half_diag = math.sqrt(half_x * half_x + half_z * half_z)
		local query_r = half_diag + SNOWBLOCKER_DIST + 1
		
		local ents = TheSim:FindEntities(cx, 0, cz, query_r, nil, SNOWBLOCKER_NOT_TAGS, SNOWBLOCKER_TAGS)
		
		local blockers = {}
		
		for i = 1, #ents do
			local v = ents[i]
			
			if v and v._snowblockrange then
				local base = v._snowblockrange:value() or 0
				
				if base > 0 then
					local range = base + (range_mod or 0)
					
					if range > 0 then
						local vx, vy, vz = v.Transform:GetWorldPosition()
						
						if vx and vz then
							blockers[#blockers + 1] = {x = vx, y = vy or 0, z = vz, r2 = range * range}
						end
					end
				end
			end
		end
		
		return blockers
	end
	
	local function IsBlockedByCache(blockers, x, z)
		if RoadManager and RoadManager:IsOnRoad(x, 0, z) then
			return true
		end
		
		if blockers == nil then
			return false
		end
		
		for i = 1, #blockers do
			local b = blockers[i]
			local dx = b.x - x
			local dz = b.z - z
			local dsq = dx * dx + b.y * b.y + dz * dz
			
			if dsq <= b.r2 then
				return true
			end
		end
		
		return false
	end
	
	local function PruneWaves(waves_positions, min_x, max_x, min_z, max_z, is_in_snow)
		local eps = 0.01
		
		for key, wave in pairs(waves_positions) do
			if wave == nil or not wave:IsValid() then
				waves_positions[key] = nil
			else
				local wx, wy, wz = wave.Transform:GetWorldPosition()
				local outside = wx < min_x - eps
					or wx > max_x + eps
					or wz < min_z - eps
					or wz > max_z + eps
				
				if outside or (is_in_snow and not is_in_snow(wx, wz)) then
					wave:DoWaveFade(true, wave.Remove)
					waves_positions[key] = nil
				end
			end
		end
	end
	
	--	TODO: Angular positioning is disabled until SetWaves can recognize their old position under all camera angles, and spacing other than multiples of 2
	function self:GetWavePosition(row, line, x, y, z)
		local row_x = -((self.lines - 1) * self.spacing_x) / 2 + (line - 1) * self.spacing_x
		local row_z = -((self.rows - 1) * self.spacing_y) / 2 + (row - 1) * self.spacing_y
		
		--[[local heading = math.rad(TheCamera:GetHeadingTarget())
		local heading_cos = math.cos(heading)
		local heading_sin = math.sin(heading)
		
		local rotated_x = row_x * heading_cos - row_z * heading_sin
		local rotated_z = row_x * heading_sin + row_z * heading_cos
		
		return Vector3(x + rotated_x, 0, z + rotated_z)]]
		return Vector3(x + row_x, 0, z + row_z)
	end
	
	function self:RemoveWaves()
		batch_index = 1
		batch_total = 0
		
		for pt_str, wave in pairs(self.waves_positions) do
			if wave and wave:IsValid() then
				wave:DoWaveFade(true, wave.Remove)
			end
		end
		
		self.waves_positions = {}
		self.last_tile = {}
	end
	
	function self:SetWaves()
		local cx, cy, cz = TheWorld.Map:GetTileCenterPoint(TheCamera.currentpos:Get())
		local tile_x, tile_y = TheWorld.Map:GetTileCoordsAtPoint(cx, cy, cz)
		local tile_changed = tile_x ~= self.last_tile[1] or tile_y ~= self.last_tile[2]
		
		local half_x = ((self.lines - 1) * self.spacing_x) / 2
		local half_z = ((self.rows - 1) * self.spacing_y) / 2
		
		if tile_changed then
			if self.last_tile[1] then
				PruneWaves(self.waves_positions, cx - half_x, cx + half_x, cz - half_z, cz + half_z)
			end
			
			batch_index = 1
			batch_total = self.rows * self.lines
			self.last_tile = {tile_x, tile_y}
		end
		
		if self.blocker_update then
			self.blocker_update = nil
		end
		
		if batch_index > batch_total then
			return
		end
		
		local blocker_cache = QueryBlockerCache(cx, cz, half_x, half_z, TUNING.POLAR_SNOW_FORGIVENESS.SNOWWAVE)
		
		local function IsInSnow(x, z)
			return TheWorld.Map:GetTileAtPoint(x, 0, z) == WORLD_TILES.POLAR_SNOW and not IsBlockedByCache(blocker_cache, x, z)
		end
		
		local processed = 0
		while processed < BATCH_MAX_WAVES and batch_index <= batch_total do
			local row = math.floor((batch_index - 1) / self.lines) + 1
			local line = (batch_index - 1) % self.lines + 1
			local pt = self:GetWavePosition(row, line, cx, cy, cz)
			
			local pt_key = GetWaveKey(pt.x, pt.z, self.spacing_x, self.spacing_y)
			local wave = self.waves_positions[pt_key]
			
			if wave and not wave:IsValid() then
				self.waves_positions[pt_key] = nil
				wave = nil
			end
			
			local insnow = IsInSnow(pt.x, pt.z)
			
			if wave == nil and insnow then
				wave = SpawnPrefab("snowwave")
				
				if wave then
					wave.Transform:SetPosition(pt.x, pt.y, pt.z)
					self.waves_positions[pt_key] = wave
					
					wave:DoWaveFade()
				end
			elseif wave then
				if not insnow and not wave._fading then
					wave:DoWaveFade(true)
				elseif insnow and wave._fading then
					wave:DoWaveFade()
				end
			end
			
			batch_index = batch_index + 1
			processed = processed + 1
		end
		
		if batch_index > batch_total then
			PruneWaves(self.waves_positions, cx - half_x, cx + half_x, cz - half_z, cz + half_z, IsInSnow)
		end
	end
	
	function self:SpawnWaves()
		self:RemoveWaves()
		self:SetWaves()
	end
	
	function self:IsEnabled()
		return self.enabled or not IsTableEmpty(self.enablers)
	end
	
	function self:AddEnabler(src, enabled)
		if src then
			self.enablers[src] = enabled or nil
		end
		
		local gotenablers = not IsTableEmpty(self.enablers)
		
		if (self.in_polar or gotenablers) and not self.enabled then
			self:Enable(true)
		elseif not self.in_polar and self.enabled and not gotenablers then
			self:Enable(false)
		end
	end
	
	function self:Enable(enabled)
		self.enabled = enabled or false
		
		if self:IsEnabled() then
			self:SpawnWaves()
			inst:StartUpdatingComponent(self)
			
			-- For fires or other blockers that don't update the client
			if self.update_internal == nil then
				self.update_internal = inst:DoPeriodicTask(TUNING.SNOWWAVER_UPDATE_RATE, function()
					self.blocker_update = true
				end)
				
				inst:ListenForEvent("snowwave_blockerupdate", OnSnowBlockRangeDirty)
			end
		elseif self.update_internal then
			self.update_internal:Cancel()
			self.update_internal = nil
			
			inst:RemoveEventCallback("snowwave_blockerupdate", OnSnowBlockRangeDirty)
		end
	end
	
	function self:OnUpdate(dt)
		if not self:IsEnabled() then
			self:RemoveWaves()
			inst:StopUpdatingComponent(self)
			
			return
		end
		
		local tile_changed = false
		
		if self.last_tile[1] then
			local cx, cy, cz = TheWorld.Map:GetTileCenterPoint(TheCamera.currentpos:Get())
			local tx, ty = TheWorld.Map:GetTileCoordsAtPoint(cx, cy, cz)
			
			tile_changed = tx ~= self.last_tile[1] or ty ~= self.last_tile[2]
		end
		
		if self.blocker_update or tile_changed or batch_index <= batch_total then
			self:SetWaves()
		end
	end
	
	--
	
	local function OnPlayerActivated(inst, player)
		if _player ~= player then
			if _player == nil then
				self.setinpolarfn = function(src, enable)
					OnInPolar(self, enable)
				end
				
				inst:ListenForEvent("setinpolar", self.setinpolarfn, player)
			end
			
			_player = player
		end
	end
	
	local function OnPlayerDeactivated(inst, player)
		if _player == player then
			if self.setinpolarfn then
				inst:RemoveEventCallback("setinpolar", self.setinpolarfn, _player)
			end
			
			_player = nil
		end
	end
	
	if TUNING.POLAR_WAVES_ENABLED then
		self.blocker_update = true
		
		inst:ListenForEvent("playeractivated", OnPlayerActivated)
		inst:ListenForEvent("playerdeactivated", OnPlayerDeactivated)
	end
end)