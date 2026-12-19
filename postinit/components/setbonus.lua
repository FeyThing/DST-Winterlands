local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local SetBonus = require("components/setbonus")
	
	local Old_HasSetBonus = SetBonus._HasSetBonus
	function SetBonus:_HasSetBonus(inventory, ...)
		if inventory and self.setname == EQUIPMENTSETNAMES.POLARGEM then
			local head, body, hands = inventory.equipslots[EQUIPSLOTS.HEAD], inventory.equipslots[EQUIPSLOTS.BODY], inventory.equipslots[EQUIPSLOTS.HANDS]
			
			if hands and hands.components.setbonus and hands.components.setbonus.setname == EQUIPMENTSETNAMES.POLARGEM then
				if body and body.components.setbonus and body.components.setbonus.setname == EQUIPMENTSETNAMES.POLARGEM then
					return true, EQUIPMENTSETNAMES.POLARGEM
				elseif head and head.components.setbonus and head.components.setbonus.setname == EQUIPMENTSETNAMES.POLARGEM then
					return true, EQUIPMENTSETNAMES.POLARGEM
				end
			end
		end
		
		return Old_HasSetBonus(self, inventory, ...)
	end