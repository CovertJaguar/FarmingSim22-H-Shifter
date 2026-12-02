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

-- True for the vehicle the player is sitting in. Implements are "active for
-- input" as well while they are attached (and some of them have their own
-- motor), but the player is not inside them, so they must never own the gates.
local function isDrivenByPlayer(vehicle)
    return vehicle.getIsEntered ~= nil and vehicle:getIsEntered()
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

-- FS22 has a few kinds of transmissions and they need different handling:
--
--   * CVT / hydrostat: no gear table. Direction *is* the drive mode; the gear
--     gates select forward drive and R selects reverse.
--   * Gearbox: forward gears plus a separate reverse gear (`directionChange
--     useGear`), with or without ranges. R engages the reverse gear, so the
--     gear gates are always forward gears.
--   * Ranges: gear groups where one range is reverse (the Valmet "R" range).
--     R enters and leaves the range, the gear gates select a gear inside it.
local function isGearless(motor)
    return motor.forwardGears == nil and motor.backwardGears == nil
end

-- Has a dedicated reverse gear that the direction change engages.
local function hasReverseGear(motor)
    return not isGearless(motor) and motor.directionChangeUseGear == true
end

-- A reverse *range* means the gear gates select reverse gears while it is
-- active: a reverse gear group, or a gearbox where the direction only flips the
-- sign of the same gear ratios (no dedicated reverse gear).
local function isInReverseRange(motor)
    return not isGearless(motor) and not hasReverseGear(motor) and isReverse(motor)
end

function F22_HShifter.actionEventReverse(vehicle, actionName, inputValue, callbackState, isAnalog)
    local spec = vehicle.spec_motorized
    if spec == nil or spec.motor == nil or not isDrivenByPlayer(vehicle) then
        return
    end

    if inputValue > 0 then
        local motor = spec.motor
        if hasReverseGear(motor) then
            -- Dedicated reverse gear (with or without ranges): R is the reverse
            -- gear, never a way back to forward. A forward gear gate returns.
            if motor.currentDirection == nil or motor.currentDirection >= 0 then
                motor:changeDirection(-1)
            elseif motor.gear == nil or motor.gear == 0 then
                -- Already pointing backwards but in neutral (parked in reverse,
                -- or the gate was released): re-apply the direction change so the
                -- reverse gear is engaged again.
                motor:changeDirection(-1, true)
            end
        elseif not isGearless(motor) then
            -- Ranges (or a gearbox where the direction only flips the ratios):
            -- R toggles in and out of the reverse state.
            if motor.currentDirection ~= nil and motor.currentDirection < 0 then
                motor:changeDirection(1)
            else
                motor:changeDirection(-1)
            end
        elseif motor.currentDirection == nil or motor.currentDirection >= 0 then
            -- CVT: R always means reverse.
            motor:changeDirection(-1)
        end
    else
        local gearsStillHeld = spec.motor.F22ActiveGears ~= nil and next(spec.motor.F22ActiveGears) ~= nil

        if not gearsStillHeld then
            if isGearless(spec.motor) then
                -- CVT: neutral is direction 0
                spec.motor.currentDirection = 0
            elseif hasReverseGear(spec.motor) then
                -- The direction change engages the reverse gear (with a change
                -- delay). Cancelling it here is what used to make the vehicle
                -- refuse to reverse after tapping R, so leave it engaged.
            else
                -- Releasing the R gate must leave a range gearbox in neutral.
                -- Inside a reverse range the previous gear index would
                -- otherwise be applied in the R range, selecting the wrong gear.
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
    if spec == nil or spec.motor == nil or not isDrivenByPlayer(vehicle) then
        return
    end

    local motor = spec.motor

    if inputValue > 0 then
        print(string.format("F22 H-Shifter: gear %s pressed, dir=%s group=%s gears=%s gear=%s target=%s", tostring(callbackState), tostring(motor.currentDirection), tostring(motor.activeGearGroupIndex), tostring(motor.currentGears ~= nil), tostring(motor.gear), tostring(motor.targetGear)))

        motor.F22ActiveGears = motor.F22ActiveGears or {}
        motor.F22ActiveGears[callbackState] = true

        -- While a reverse range is active (a reverse group, or a gearbox whose
        -- direction only flips the gear ratios) the gates select gears inside
        -- that range, so forcing forward would reject them. With a dedicated
        -- reverse gear, every gate is a forward gear: shifting out of reverse
        -- into 1st must not need an extra R press first.
        local reverse = isInReverseRange(motor)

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
            if isGearless(motor) then
                -- gearless (hydrostat/CVT) machine: neutral is direction 0
                motor.currentDirection = 0
            else
                -- Releasing a gear gate must leave the gearbox in neutral.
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

    -- Only the vehicle the player is in handles the gates. Attached implements
    -- are active for input too, and FS22 gives the *selected* object priority
    -- over the tractor, so selecting an implement with its own motor (the
    -- Vermeer BC1000XL chipper, for example) made it swallow every gate press
    -- and the tractor stopped shifting.
    if self.isClient and isActiveForInputIgnoreSelection and isDrivenByPlayer(self) then
        local spec = self.spec_motorized

        -- Nothing is engaged here on purpose. Taking control of a vehicle or
        -- switching to another tool re-registers the actions and used to reset a
        -- vehicle parked in reverse to forward, which also selected a forward
        -- gear. Gears must only change when the shifter itself is pressed.

        if spec ~= nil and spec.actionEvents ~= nil then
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
