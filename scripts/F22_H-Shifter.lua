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
    if motor.currentDirection == 1 then
        return
    end

    -- Covers both reverse (-1) and neutral (0): releasing a gate on a gearless
    -- machine parks the direction at 0, so a forward gear must re-engage it.
    motor:changeDirection(1)

    -- Fallback for vehicles that reject a direction change while the gearbox
    -- is still busy: set the direction and swap the gear table directly.
    if motor.currentDirection ~= 1 then
        motor.currentDirection = 1
        if motor.forwardGears ~= nil then
            motor.currentGears = motor.forwardGears
        end
        if motor.gearGroups ~= nil and motor.activeGearGroupIndex ~= nil then
            local group = motor.gearGroups[motor.activeGearGroupIndex]
            if group ~= nil and group.ratio ~= nil and group.ratio < 0 and motor.defaultGearGroup ~= nil then
                motor.activeGearGroupIndex = motor.defaultGearGroup
                pcall(SpecializationUtil.raiseEvent, motor.vehicle, "onGearGroupChanged", motor.activeGearGroupIndex, 0)
            end
        end
        pcall(SpecializationUtil.raiseEvent, motor.vehicle, "onGearDirectionChanged", motor.currentDirection)
    end
end

local originalSelectGear = VehicleMotor.selectGear

function VehicleMotor:selectGear(gearIndex, activation)
    if activation and gearIndex ~= nil and gearIndex > 0 and not F22_HShifter.skipForceForward then
        forceForward(self)
    end

    return originalSelectGear(self, gearIndex, activation)
end

-- True when the transmission is currently in a reverse range: either the
-- direction is reverse (backwardGears) or the active gear group has a negative
-- ratio (reverse group, e.g. Valmet 880-980 "R" range).
local function isReverse(motor)
    if motor.currentDirection ~= nil and motor.currentDirection < 0 then
        return true
    end

    if motor.gearGroups ~= nil and motor.activeGearGroupIndex ~= nil then
        local group = motor.gearGroups[motor.activeGearGroupIndex]
        if group ~= nil and group.ratio ~= nil and group.ratio < 0 then
            return true
        end
    end

    return false
end

-- Reverse action: FS22 keeps dropping CHANGE_DRIVING_DIRECTION from wheel
-- devices, so the mod provides its own action (F22HS_REVERSE) for the R gate.

function F22_HShifter.actionEventReverse(vehicle, actionName, inputValue, callbackState, isAnalog)
    local spec = vehicle.spec_motorized
    if spec == nil or spec.motor == nil then
        return
    end

    if inputValue > 0 then
        -- Toggle: from reverse the R gate returns to forward. Without this there is
        -- no way out of a reverse range once the H gates select reverse gears.
        if spec.motor.currentDirection ~= nil and spec.motor.currentDirection < 0 then
            spec.motor:changeDirection(1)
        else
            spec.motor:changeDirection(-1)
        end
    else
        local gearsStillHeld = spec.motor.F22ActiveGears ~= nil and next(spec.motor.F22ActiveGears) ~= nil

        if not gearsStillHeld then
            if spec.motor.forwardGears == nil and spec.motor.backwardGears == nil then
                spec.motor.currentDirection = 0
            else
                -- releasing the R gate puts the gearbox in neutral
                spec.motor:selectGear(0, false)
                if spec.motor.targetGear ~= 0 or spec.motor.gear ~= 0 then
                    spec.motor.targetGear = 0
                    spec.motor.gear = 0
                    spec.motor.minGearRatio = 0
                    spec.motor.maxGearRatio = 0
                    SpecializationUtil.raiseEvent(spec.motor.vehicle, "onGearChanged", 0, 0, 0)
                end
            end
        end
        print(string.format("F22 H-Shifter: reverse released, dir=%s gear=%s target=%s", tostring(spec.motor.currentDirection), tostring(spec.motor.gear), tostring(spec.motor.targetGear)))
    end
end

-- Gear gates are handled by the mod as well, so they work on vehicles without
-- a manual gearbox (hydrostat/CVT): FS22 only registers the vanilla
-- SHIFT_GEAR_SELECT_* actions on vehicles that actually have gears.
function F22_HShifter.actionEventGear(vehicle, actionName, inputValue, callbackState, isAnalog)
    local spec = vehicle.spec_motorized
    if spec == nil or spec.motor == nil then
        return
    end

    local motor = spec.motor

    if inputValue > 0 then
        print(string.format("F22 H-Shifter: gear %s pressed, dir=%s group=%s gears=%s gear=%s target=%s", tostring(callbackState), tostring(motor.currentDirection), tostring(motor.activeGearGroupIndex), tostring(motor.currentGears ~= nil), tostring(motor.gear), tostring(motor.targetGear)))

        motor.F22ActiveGears = motor.F22ActiveGears or {}
        motor.F22ActiveGears[callbackState] = true

        local gearless = motor.forwardGears == nil and motor.backwardGears == nil
        local reverse = not gearless and isReverse(motor)

        -- In a reverse range (backwardGears or a negative gear group) the gates
        -- select gears 1..7 inside that range; forcing forward would reject them
        -- and drop the transmission to neutral.
        if not reverse then
            forceForward(motor)
        end

        if motor.currentGears ~= nil then
            if reverse then
                F22_HShifter.skipForceForward = true
            end
            motor:selectGear(callbackState, true)
            F22_HShifter.skipForceForward = false
        end
        print(string.format("F22 H-Shifter: gear %s press done, dir=%s group=%s gear=%s target=%s", tostring(callbackState), tostring(motor.currentDirection), tostring(motor.activeGearGroupIndex), tostring(motor.gear), tostring(motor.targetGear)))
    else
        -- A quick gate change can deliver the new press before the old release.
        -- Only go neutral when no gate is still held, otherwise the old release
        -- cancels the gear that was just selected.
        if motor.F22ActiveGears ~= nil then
            motor.F22ActiveGears[callbackState] = nil
        end
        local gearsStillHeld = motor.F22ActiveGears ~= nil and next(motor.F22ActiveGears) ~= nil

        if not gearsStillHeld then
            if motor.forwardGears == nil and motor.backwardGears == nil then
                -- gearless (hydrostat/CVT) machine: neutral is direction 0
                motor.currentDirection = 0
            else
                -- releasing the gate must leave the gearbox in neutral
                motor:selectGear(0, false)
                if motor.targetGear ~= 0 or motor.gear ~= 0 then
                    motor.targetGear = 0
                    motor.gear = 0
                    motor.minGearRatio = 0
                    motor.maxGearRatio = 0
                    SpecializationUtil.raiseEvent(motor.vehicle, "onGearChanged", 0, 0, 0)
                end
            end
        end
        print(string.format("F22 H-Shifter: gear %s released, dir=%s gear=%s target=%s", tostring(callbackState), tostring(motor.currentDirection), tostring(motor.gear), tostring(motor.targetGear)))
    end
end

local originalOnRegisterActionEvents = Motorized.onRegisterActionEvents

function Motorized:onRegisterActionEvents(isActiveForInput, isActiveForInputIgnoreSelection)
    originalOnRegisterActionEvents(self, isActiveForInput, isActiveForInputIgnoreSelection)

    -- While a front loader (or another selectable object) is selected, the tractor
    -- is still the controlled vehicle even though it is no longer "active for
    -- input ignoring selection". Register the gates anyway so shifting keeps
    -- working in that mode.
    local isControlledVehicle = g_currentMission ~= nil and g_currentMission.controlledVehicle == self

    if self.isClient and (isActiveForInputIgnoreSelection or isControlledVehicle) then
        local spec = self.spec_motorized

        -- A vehicle left parked in reverse keeps that direction in memory. When the
        -- player takes control again the R gate would toggle forward, making reverse
        -- appear to need a forward gear first. Start a stopped vehicle in forward.
        if self.isServer and spec ~= nil and spec.motor ~= nil then
            local motor = spec.motor
            if motor.currentDirection ~= nil and motor.currentDirection < 0
                and (motor.gear == nil or motor.gear == 0)
                and (motor.targetGear == nil or motor.targetGear == 0)
                and self:getLastSpeed() < 1.0 then
                forceForward(motor)
            end
        end

        if spec ~= nil and spec.actionEvents ~= nil then
            -- The base game only adds the clutch axis while the vehicle is active
            -- for input ignoring selection. With a tool selected, the clutch pedal
            -- stops working and FS22 then refuses every gear change in
            -- manual-with-clutch mode. Put the clutch back for the controlled
            -- vehicle so the driver still has to use it, as intended.
            if not isActiveForInputIgnoreSelection and isControlledVehicle and spec.motor ~= nil
                and spec.motor.gearShiftMode == VehicleMotor.SHIFT_MODE_MANUAL_CLUTCH
                and spec.motor.gearType ~= VehicleMotor.TRANSMISSION_TYPE.POWERSHIFT then
                local _, clutchId = self:addActionEvent(spec.actionEvents, InputAction.AXIS_CLUTCH_VEHICLE, self,
                    Motorized.actionEventClutch, false, false, true, true, nil)
                if clutchId ~= nil then
                    g_inputBinding:setActionEventTextVisibility(clutchId, false)
                end
            end

            local _, reverseId = self:addActionEvent(spec.actionEvents, InputAction.F22HS_REVERSE, self,
                F22_HShifter.actionEventReverse, true, true, false, true, nil)
            if reverseId ~= nil then
                g_inputBinding:setActionEventTextVisibility(reverseId, false)
            end

            for i = 1, 7 do
                local gearAction = InputAction["F22HS_GEAR_" .. i]
                if gearAction ~= nil then
                    local _, gearId = self:addActionEvent(spec.actionEvents, gearAction, self,
                        F22_HShifter.actionEventGear, true, true, false, true, i)
                    if gearId ~= nil then
                        g_inputBinding:setActionEventTextVisibility(gearId, false)
                    end
                end
            end
        end
    end
end

print("F22 H-Shifter loaded")
