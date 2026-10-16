--!strict
--!optimize 2
--!native

const usedIDs: { [string]: number } = {}
const pushedIds: { string } = {}
local newID = false
local nextWidgetId: string? = nil

const pushId = function(id: string, isNew: boolean?)
    table.insert(pushedIds, id)
    newID = isNew == true
end

const popId = function()
    table.remove(pushedIds)
end

const setNextWidgetId = function(id: string)
    nextWidgetId = id
end

const resetFrame = function()
    table.clear(usedIDs)
end

const buildStackFingerprint = function(startLevel: number): string
    local parts = {}
    local level = startLevel

    while true do
        local line = debug.info(level, "l")
        if line == nil or line == -1 then
            break
        end
        table.insert(parts, `+{line}`)
        level += 1
    end

    return table.concat(parts)
end

const registerOccurrence = function(fingerprint: string): number
    local seenCount = (usedIDs[fingerprint] or 0) + 1
    usedIDs[fingerprint] = seenCount
    return seenCount
end

const getID = function(levelsToIgnore: number): string
    if nextWidgetId then
        local overrideID = nextWidgetId
        nextWidgetId = nil
        return overrideID
    end

    local stackFingerprint = buildStackFingerprint(1 + (levelsToIgnore or 1))
    local occurrence = registerOccurrence(stackFingerprint)

    if #pushedIds == 0 then
        return `{stackFingerprint}:{occurrence}`
    end

    local pushedSuffix = table.concat(pushedIds, "\\")

    if newID then
        newID = false
        return `{stackFingerprint}::{pushedSuffix}`
    end

    return `{stackFingerprint}:{occurrence}:{pushedSuffix}`
end

return {
    getID = getID,
    pushId = pushId,
    popId = popId,
    setNextWidgetId = setNextWidgetId,
    resetFrame = resetFrame,
}