local ENV = env
GLOBAL.setfenv(1, GLOBAL)

local SlipperyFeet = require("components/slipperyfeet")

local SourceModifierList = require("util/sourcemodifierlist")

local function OnPolarIce(inst, on_polar_ice)
	local self = inst.components.slipperyfeet
	
	if self then
		self.OnOceanIce(inst, on_polar_ice)
	end
end

local OldSlipperyFeet_ctor = SlipperyFeet._ctor
SlipperyFeet._ctor = function(self, ...)
	OldSlipperyFeet_ctor(self, ...)
	
	self._slipperiness_modifiers = SourceModifierList(self.inst, 1, SourceModifierList.multiply) -- New source list for equipment & such that reduces slipperiness
	
	self.OnPolarIce = OnPolarIce
	
	self.inst:ListenForEvent("on_POLAR_ICE_tile", self.OnPolarIce)
end

function SlipperyFeet:SetSlipperinessModifier(source, amount, key)
	self._slipperiness_modifiers:SetModifier(source, amount, key)
end

function SlipperyFeet:RemoveSlipperinessModifier(source, key)
	self._slipperiness_modifiers:RemoveModifier(source, key)
end

local OldDoDelta = SlipperyFeet.DoDelta
function SlipperyFeet:DoDelta(delta, ...)
	if delta > 0 then
		delta = delta * self._slipperiness_modifiers:Get()
	end
	
	OldDoDelta(self, delta, ...)
end