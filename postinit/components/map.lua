local ENV = env
GLOBAL.setfenv(1, GLOBAL)

function Map:IsPolarSnowAtPoint(x, y, z, snow_only)
	return self:GetTileAtPoint(x, y, z) == WORLD_TILES.POLAR_SNOW
end

local SNOWBLOCKER_TAGS = {"snowblocker", "fire", "HASHEATER"}
local SNOWBLOCKER_NOT_TAGS = {"INLIMBO", "blueflame", "fx"} -- Don't include inventory fires like torch cause that would make walking trough snow too trivial
local SNOWBLOCKER_DIST = 10

function Map:IsPolarSnowBlocked(x, y, z, range_mod)
	if RoadManager and RoadManager:IsOnRoad(x, 0, z) then
		return true
	end
	
	local ents = TheSim:FindEntities(x, y, z, SNOWBLOCKER_DIST, nil, SNOWBLOCKER_NOT_TAGS, SNOWBLOCKER_TAGS)
	for i, v in ipairs(ents) do
		local ent_range = 0 --(v._snowblockrange == nil and v:HasTag("fire") and TUNING.SNOW_BLOCK_RANGES.FIRE) or 0
		--					^ OLD METHOD NO LONGER IN USE, 'fire' tagged range is now determined by their firefx's own _snowblockrange
		
		-- Mostly use range_mod for forgiveness, snowwaves might not display due to the grid pattern while there can be microscopic gaps between blockers
		local range = math.max(v._snowblockrange and v._snowblockrange:value() or 0, ent_range)
		if range > 0 then
			range = range + (range_mod or 0)
		end
		
		local dist = v:GetDistanceSqToPoint(x, y, z)
		if range > 0 and dist <= range * range then
			return true
		end
	end
	
	return false
end

--

require("components/map")

local OldIsOceanIceAtPoint = Map.IsOceanIceAtPoint
function Map:IsOceanIceAtPoint(x, y, z, ...)
	return OldIsOceanIceAtPoint(self, x, y, z, ...) or self:GetTileAtPoint(x, y, z) == WORLD_TILES.POLAR_ICE
end

local ICE_CRACK_TAGS = {"ice_crack_fx"}
local ICE_PROTECT_TAGS = {"groundhole", "icecaveshelter", "polariceplow", "pond"}

function Map:IsDemoleishableIceAtPoint(x, y, z, protection_rad_override, ignore_ents) -- Confirms deployment for Ice Demoleisher & for each tile of the 3x3 grid
	local crack = TheSim:FindEntities(x, y, z, 0.5, nil, nil, ICE_CRACK_TAGS)
	local ents = TheSim:FindEntities(x, y, z, protection_rad_override or 6, nil, nil, ICE_PROTECT_TAGS)
	
	if #crack > 0 then
		return false, "CRACKING"
	end
	for i, v in ipairs(ents) do
		if ignore_ents == nil or not table.contains(ignore_ents, v) then
			return false, "PROTECTED"
		end
	end
	
	local tile = self:GetTileAtPoint(x, y, z)
	return tile == WORLD_TILES.OCEAN_ICE or tile == WORLD_TILES.POLAR_ICE
end

local OldIsOceanOrIceAtPoint = IsOceanOrIceAtPoint
function IsOceanOrIceAtPoint(x, y, z, ...)
	-- This patch would become useless if they end up using Map.IsOceanIceAtPoint as we already patch this, or change to any slippery tile in tile data. This would be way better...
	
	local tx, ty = TheWorld.Map:GetTileXYAtPoint(x, y, z)
	local tile = TheWorld.Map:GetTile(tx, ty)
	
	local isocean = TileGroupManager:IsOceanTile(tile)
	
	if tile == WORLD_TILES.POLAR_ICE then
		return true, true
	elseif TheWorld.Map:IsVisualGroundAtPoint(x, y, z) then
		local cx, _, cz = TheWorld.Map:GetTileCenterPoint(tx, ty)
		
		if not (cx == x and cz == z) then
			local txa, txb
			if x > cx then
				txa, txb = tx, tx + 1
			elseif x < cx then
				txa, txb = tx - 1, tx
			else
				txa, txb = tx, tx
			end
			
			local tya, tyb
			if z > cz then
				tya, tyb = ty, ty + 1
			elseif z < cz then
				tya, tyb = ty - 1, ty
			else
				tya, tyb = ty, ty
			end
			
			for tx1 = txa, txb do
				for ty1 = tya, tyb do
					if TheWorld.Map:GetTile(tx1, ty1) == WORLD_TILES.POLAR_ICE then
						return true, true
					end
				end
			end
		end
	end
	
	return OldIsOceanOrIceAtPoint(x, y, z, ...)
end

function Map:IsSurroundedByWaterOrIce(x, y, z, radius) -- Used for spawning sharkboi_arena_shadow around ice tiles without making the shadow overlap with other solid tile (ugly)
	radius = radius + 1
	local num_edge_points = math.ceil((radius * 2) / 4) - 1
	
	if not IsOceanOrIceAtPoint(x + radius, y, z + radius) then return false end
	if not IsOceanOrIceAtPoint(x - radius, y, z + radius) then return false end
	if not IsOceanOrIceAtPoint(x + radius, y, z - radius) then return false end
	if not IsOceanOrIceAtPoint(x - radius, y, z - radius) then return false end
	
	if num_edge_points == 0 then
		return true
	end
	
	local dist = (radius * 2) / (num_edge_points + 1)
	
	for i = 1, num_edge_points do
		local idist = dist * i
		
		if not IsOceanOrIceAtPoint(x - radius + idist, y, z + radius) then return false end
		if not IsOceanOrIceAtPoint(x - radius + idist, y, z - radius) then return false end
		if not IsOceanOrIceAtPoint(x - radius, y, z - radius + idist) then return false end
		if not IsOceanOrIceAtPoint(x + radius, y, z - radius + idist) then return false end
	end
	
	for i = 1, num_edge_points do
		local idist = dist * i
		
		for j = 1, num_edge_points do
			local jdist = dist * j
			
			if not IsOceanOrIceAtPoint(x - radius + idist, y, z - radius + jdist) then
				return false
			end
		end
	end
	
	return true
end