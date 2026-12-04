-- FS22 H-Shifter reverse-range logic test
Motorized = { onRegisterActionEvents = function() end }
InputAction = { F22HS_REVERSE = 'F22HS_REVERSE' }
for i = 1, 7 do InputAction['F22HS_GEAR_' .. i] = 'F22HS_GEAR_' .. i end
g_inputBinding = { setActionEventTextVisibility = function() end }
SpecializationUtil = { raiseEvent = function() end }

VehicleMotor = {
    selectGear = function(self, gearIndex, activation)
        self.lastSelect = gearIndex
        self.lastSelectActive = activation
        if activation then
            if gearIndex > 0 then self.gear = gearIndex else self.gear = 0 end
        else
            self.gear = 0
        end
    end
}

-- Load the mod from the repository root, relative to this test file.
local scriptPath = debug.getinfo(1, 'S').source:gsub('^@', '')
local testDir = scriptPath:match('^(.*)[/\\][^/\\]*$') or '.'
local modRoot = testDir:match('^(.*)[/\\][^/\\]*$') or testDir
assert(loadfile(modRoot .. '/scripts/F22_H-Shifter.lua'))()

local function newMotor(opts)
    local motor = {
        currentDirection = opts.dir or 1,
        forwardGears = opts.forwardGears,
        backwardGears = opts.backwardGears,
        currentGears = opts.currentGears or opts.forwardGears,
        gearGroups = opts.gearGroups,
        activeGearGroupIndex = opts.group or 1,
        gear = 0,
        targetGear = 0,
        vehicle = {},
        directionCalls = {},
        selectCalls = {},
        setGearCalls = {},
        clutchBlocked = opts.clutchBlocked or false,
        directionChangeUseGear = opts.useGear or false,
        directionChangeUseGroup = opts.useGroup or false,
    }
    function motor:changeDirection(direction, force)
        table.insert(self.directionCalls, { direction = direction, force = force })
        if self.directionChangeUseGear then
            self.currentGears = direction == -1 and (self.backwardGears or self.forwardGears) or self.forwardGears
            self.targetGear = 1
        end
        if self.gearGroups ~= nil then
            if direction == -1 then
                for i, g in ipairs(self.gearGroups) do
                    if g.ratio < 0 then self.activeGearGroupIndex = i; break end
                end
            elseif direction == 1 then
                for i, g in ipairs(self.gearGroups) do
                    if g.ratio > 0 then self.activeGearGroupIndex = i; break end
                end
            end
        end
        self.currentDirection = direction
    end
    function motor:selectGear(g, a)
        table.insert(self.selectCalls, { g = g, a = a })
        VehicleMotor.selectGear(self, g, a)
    end
    return motor
end

local function vehicle(motor) return { spec_motorized = { motor = motor }, getIsEntered = function() return true end } end
local function pressGear(motor, gate) F22_HShifter.actionEventGear(vehicle(motor), 'a', 1, gate, false) end
local function releaseGear(motor, gate) F22_HShifter.actionEventGear(vehicle(motor), 'a', 0, gate, false) end
local function pressReverse(motor) F22_HShifter.actionEventReverse(vehicle(motor), 'a', 1, nil, false) end
local function releaseReverse(motor) F22_HShifter.actionEventReverse(vehicle(motor), 'a', 0, nil, false) end

local failures = 0
local function check(label, ok, detail)
    if ok then print('PASS: ' .. label)
    else failures = failures + 1; print('FAIL: ' .. label .. ' (' .. tostring(detail) .. ')') end
end

local gears = { { ratio = 0.1 }, { ratio = 0.2 }, { ratio = 0.3 }, { ratio = 0.4 } }

-- 1. Valmet-style reverse group (negative group ratio): gear gate selects inside it
local m = newMotor({ forwardGears = gears, currentGears = gears, gearGroups = { { ratio = -1 }, { ratio = 1 } }, group = 1, dir = -1 })
pressGear(m, 1)
check('reverse group: gear 1 selected', m.gear == 1, 'gear=' .. tostring(m.gear))
check('reverse group: direction not forced forward', m.currentDirection == -1 and #m.directionCalls == 0,
    'dir=' .. tostring(m.currentDirection) .. ' calls=' .. #m.directionCalls)
check('reverse group: still in group 1', m.activeGearGroupIndex == 1, 'group=' .. tostring(m.activeGearGroupIndex))

-- 2. Reverse group while direction flag says forward (group is the truth)
local m2 = newMotor({ forwardGears = gears, currentGears = gears, gearGroups = { { ratio = -1 }, { ratio = 1 } }, group = 1, dir = 1 })
pressGear(m2, 3)
check('negative group wins over direction flag', m2.gear == 3 and m2.currentDirection == 1 and #m2.directionCalls == 0,
    'gear=' .. tostring(m2.gear) .. ' dir=' .. tostring(m2.currentDirection))

-- 3. Forward group: no forward forcing needed
local m3 = newMotor({ forwardGears = gears, currentGears = gears, gearGroups = { { ratio = -1 }, { ratio = 1 } }, group = 2, dir = 1 })
pressGear(m3, 2)
check('forward group: gear selected', m3.gear == 2 and #m3.directionCalls == 0)

-- 4. Neutral direction: forward gear engages direction 1 and selects
local m4 = newMotor({ forwardGears = gears, currentGears = gears, dir = 0 })
pressGear(m4, 2)
check('neutral: direction set forward', m4.currentDirection == 1, 'dir=' .. tostring(m4.currentDirection))
check('neutral: gear selected', m4.gear == 2, 'gear=' .. tostring(m4.gear))

-- 5. Plain gearbox (single reverse gear, no gear groups): a gear gate is always
--    a forward gear, even while the gearbox is in reverse
local back = { { ratio = -0.1 }, { ratio = -0.2 } }
local m5 = newMotor({ forwardGears = gears, backwardGears = back, currentGears = back, dir = -1, useGear = true })
pressGear(m5, 2)
check('plain gearbox: gate leaves reverse for forward', m5.gear == 2 and m5.currentDirection == 1,
    'gear=' .. tostring(m5.gear) .. ' dir=' .. tostring(m5.currentDirection))
check('plain gearbox: forward gears restored', m5.currentGears == gears, 'currentGears~=forwardGears')

-- 6. Gearless machine still drives forward on a gear gate
local m6 = newMotor({ forwardGears = nil, backwardGears = nil, currentGears = nil, dir = 0 })
pressGear(m6, 1)
check('gearless: direction set forward', m6.currentDirection == 1, 'dir=' .. tostring(m6.currentDirection))

-- 7. Release gate -> neutral
releaseGear(m5, 2)
check('release: gear 0', m5.gear == 0, 'gear=' .. tostring(m5.gear))

-- 8. R gate toggles direction
local m8 = newMotor({ forwardGears = gears, currentGears = gears, dir = 1 })
pressReverse(m8)
check('R press: reverse', m8.currentDirection == -1, 'dir=' .. tostring(m8.currentDirection))
pressReverse(m8)
check('R press again: forward', m8.currentDirection == 1, 'dir=' .. tostring(m8.currentDirection))
releaseReverse(m8)
check('R release: neutral gear', m8.gear == 0, 'gear=' .. tostring(m8.gear))

-- 9. New gate press arrives before the old gate release: must not cancel it
local m9 = newMotor({ forwardGears = gears, currentGears = gears, dir = 1 })
pressGear(m9, 1)
pressGear(m9, 2)          -- new gate pressed
releaseGear(m9, 1)        -- old gate released afterwards
check('shift 1->2 with release last keeps gear 2', m9.gear == 2, 'gear=' .. tostring(m9.gear))
releaseGear(m9, 2)
check('release last gate: neutral', m9.gear == 0, 'gear=' .. tostring(m9.gear))

-- 10. Gear pressed while R is released: R release must not neutralise it
local m10 = newMotor({ forwardGears = gears, currentGears = gears, gearGroups = { { ratio = -1 }, { ratio = 1 } }, group = 2, dir = 1 })
pressReverse(m10)         -- reverse group
pressGear(m10, 1)         -- reverse gear 1
releaseReverse(m10)       -- R release arrives after the gear press
check('R release after gear press keeps reverse gear', m10.gear == 1, 'gear=' .. tostring(m10.gear))
check('still reverse after R release', m10.currentDirection == -1, 'dir=' .. tostring(m10.currentDirection))

-- 11. Registration only happens on the vehicle the player is sitting in
local function registerOn(isEntered)
    local registered = {}
    local veh = {
        isClient = true,
        spec_motorized = { actionEvents = {}, motor = newMotor({ forwardGears = gears, currentGears = gears, dir = 1 }) },
        getIsEntered = function() return isEntered end,
        getLastSpeed = function() return 0 end,
    }
    function veh:addActionEvent(tbl, action, target, callback, ...)
        registered[#registered + 1] = action
        tbl[action] = { actionEventId = 'id:' .. tostring(action) }
        return true, 'id:' .. tostring(action)
    end
    Motorized.onRegisterActionEvents(veh, false, true)
    return registered
end

local driven = registerOn(true)
check('registration on the driven tractor: 8 gates', #driven == 8, 'count=' .. #driven)
local towed = registerOn(false)
check('no registration on an attached implement the player is not in', #towed == 0, 'count=' .. #towed)

-- 12. A gate press on a non-entered implement (self-powered chipper) is ignored
local chipperMotor = newMotor({ forwardGears = nil, backwardGears = nil, currentGears = nil, dir = 0 })
local chipper = { spec_motorized = { motor = chipperMotor }, getIsEntered = function() return false end }
F22_HShifter.actionEventGear(chipper, 'a', 1, 2, false)
check('implement gate press ignored', chipperMotor.currentDirection == 0 and #chipperMotor.selectCalls == 0,
    'dir=' .. tostring(chipperMotor.currentDirection))

-- 12b. Taking control of a vehicle, or switching to another tool, must not
--      select a gear and must not change the parked direction
local parked = newMotor({ forwardGears = gears, backwardGears = back, currentGears = back, dir = -1, useGear = true })
local parkedVeh = {
    isClient = true,
    isServer = true,
    spec_motorized = { actionEvents = {}, motor = parked },
    getIsEntered = function() return true end,
    getLastSpeed = function() return 0 end,
}
function parkedVeh:addActionEvent(tbl, action, target, callback, ...)
    tbl[action] = { actionEventId = 'id:' .. tostring(action) }
    return true, 'id:' .. tostring(action)
end
Motorized.onRegisterActionEvents(parkedVeh, false, true)
check('vehicle entry selects no gear', parked.gear == 0 and parked.targetGear == 0 and #parked.selectCalls == 0,
    'gear=' .. tostring(parked.gear) .. ' target=' .. tostring(parked.targetGear))
check('vehicle entry leaves the parked direction alone', parked.currentDirection == -1 and #parked.directionCalls == 0,
    'dir=' .. tostring(parked.currentDirection))

-- 12c. R re-engages the reverse gear when the vehicle was parked in reverse
pressReverse(parked)
check('R on a parked reverse re-engages the reverse gear',
    #parked.directionCalls == 1 and parked.directionCalls[1].direction == -1 and parked.directionCalls[1].force == true,
    'calls=' .. #parked.directionCalls)
check('R on a parked reverse targets the reverse gear', parked.targetGear == 1,
    'target=' .. tostring(parked.targetGear))

-- 12d. CVT: R never toggles back to forward
local cvtRev = newMotor({ forwardGears = nil, backwardGears = nil, currentGears = nil, dir = -1 })
pressReverse(cvtRev)
check('CVT: R while reversing stays in reverse', cvtRev.currentDirection == -1 and #cvtRev.directionCalls == 0,
    'dir=' .. tostring(cvtRev.currentDirection))

-- 13. Gearbox with a dedicated reverse gear: R engages reverse and stays there;
--     a gear gate is what returns to forward
local truck = newMotor({ forwardGears = gears, backwardGears = back, currentGears = gears, dir = 1, useGear = true })
pressReverse(truck)
check('truck: R selects reverse', truck.currentDirection == -1 and truck.targetGear == 1,
    'dir=' .. tostring(truck.currentDirection) .. ' target=' .. tostring(truck.targetGear))
releaseReverse(truck)
check('truck: R release keeps the reverse gear', truck.currentDirection == -1 and truck.targetGear == 1,
    'dir=' .. tostring(truck.currentDirection) .. ' target=' .. tostring(truck.targetGear))
pressReverse(truck)
check('truck: R while reversing does not go forward', truck.currentDirection == -1, 'dir=' .. tostring(truck.currentDirection))
pressGear(truck, 1)
check('truck: gear gate returns to 1st forward', truck.currentDirection == 1 and truck.gear == 1,
    'dir=' .. tostring(truck.currentDirection) .. ' gear=' .. tostring(truck.gear))

-- 14. Ranged tractor with a dedicated reverse gear (groups + useGear)
local ranged = newMotor({ forwardGears = gears, backwardGears = back, currentGears = gears,
    gearGroups = { { ratio = 0.2 }, { ratio = 1 } }, group = 2, dir = 1, useGear = true })
pressReverse(ranged)
check('ranged tractor with reverse gear: R selects reverse', ranged.currentDirection == -1,
    'dir=' .. tostring(ranged.currentDirection))
pressGear(ranged, 3)
check('ranged tractor with reverse gear: gate is a forward gear', ranged.currentDirection == 1 and ranged.gear == 3,
    'dir=' .. tostring(ranged.currentDirection) .. ' gear=' .. tostring(ranged.gear))

-- 15. CVT: R selects reverse, releasing it returns to neutral
local cvt = newMotor({ forwardGears = nil, backwardGears = nil, currentGears = nil, dir = 0 })
pressReverse(cvt)
check('CVT: R selects reverse', cvt.currentDirection == -1, 'dir=' .. tostring(cvt.currentDirection))
releaseReverse(cvt)
check('CVT: releasing R returns to neutral', cvt.currentDirection == 0, 'dir=' .. tostring(cvt.currentDirection))

print(failures == 0 and 'ALL TESTS PASSED' or (failures .. ' TEST(S) FAILED'))
os.exit(failures == 0 and 0 or 1)
