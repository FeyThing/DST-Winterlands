local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local Health = require("components/health")
	
	local OldDoDelta = Health.DoDelta
	function Health:DoDelta(amount, overtime, cause, ignore_invincible, afflicter, ignore_absorb, ...)
		if EntityHasSetBonus(self.inst, EQUIPMENTSETNAMES.POLARGEM) then
			if cause == "fire" then
				amount = amount * TUNING.POLARGEM_EQUIPPABLE_FIRE_DMG_MULT
			elseif cause == "cold" then
				amount = amount * TUNING.POLARGEM_EQUIPPABLE_FREEZING_DMG_MULT
			elseif cause == "hot" then
				amount = amount * TUNING.POLARGEM_EQUIPPABLE_OVERHEAT_DMG_MULT
			end
		end
		
		if self.inst:HasTag("frozenstats") then
			WandaTimeFreezeDrain(self.inst, "health", amount, self.currenthealth, self.maxhealth, self.minhealth)
			return
		end
		
		return OldDoDelta(self, amount, overtime, cause, ignore_invincible, afflicter, ignore_absorb, ...)
	end
	
	--[[local OldIsInvincible = Health.IsInvincible
	function Health:IsInvincible(...)
		if self.inst:HasTag("frozenstats") then
			return true
		end
		
		return OldIsInvincible(self, ...)
	end]]