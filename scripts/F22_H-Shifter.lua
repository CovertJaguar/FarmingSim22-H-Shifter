-- F22 H-Shifter
--
-- Forces the driving direction forward before a forward gear is selected.
--
-- FS22 applies a gear selection to the *current* direction, so engaging 1st
-- while the gearbox is in reverse selects reverse gear 1. A direction change
-- triggered by the same button then arrives too late (or is rejected while the
-- gear is locked), leaving the vehicle stuck in reverse.
--
-- VehicleMotor.selectGear is only called from MotorGearShiftEvent (manual gear
-- selection), never from the automatic gearbox, so this only affects the
-- shifter.

F22_HShifter = {}

local function forceForward(motor)
    if motor == nil or motor.currentDirection == nil then
        return
    end
    if motor.currentDirection >= 0 then
        return
    end

    motor:changeDirection(1)

    -- Fallback for vehicles that reject a direction change while the gearbox
    -- is still busy: set the direction and swap the gear table directly.
    if motor.currentDirection < 0 then
        motor.currentDirection = 1
        if motor.forwardGears ~= nil then
            motor.currentGears = motor.forwardGears
        end
        SpecializationUtil.raiseEvent(motor.vehicle, "onGearDirectionChanged", motor.currentDirection)
    end
end

local originalSelectGear = VehicleMotor.selectGear

function VehicleMotor:selectGear(gearIndex, activation)
    if activation and gearIndex ~= nil and gearIndex > 0 then
        forceForward(self)
    end

    return originalSelectGear(self, gearIndex, activation)
end

print("F22 H-Shifter loaded")
