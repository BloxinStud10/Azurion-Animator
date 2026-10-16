--!strict
--!optimize 2
--!native

local global = shared or _G
local ccontainer = rawget(global, "Azurion")
if not ccontainer then
	repeat
		ccontainer = rawget(global, "Azurion")
		wait()
	until ccontainer
end

local cleanTasks = ccontainer.cleanTasks
local azFuncs = rawget(ccontainer, "functions")
local waitForModule = rawget(azFuncs, "waitForModule")

local CreateSignal = waitForModule("Signal")

export type ValueState<T> = {
	Changed: any,
	Destroy: (self: any) -> (),
	Value: T,
}

local DefaultValues = {
	StringValue = "",
	BoolValue = false,
	BrickColorValue = BrickColor.new("Medium stone grey"),
	CFrameValue = CFrame.identity,
	Color3Value = Color3.new(),
	IntValue = 0,
	NumberValue = 0,
	ObjectValue = nil,
	Vector3Value = vector.zero,
	Vector2Value = Vector2.new(),
	FontValue = Font.new("rbxasset://fonts/families/Legacy.json"),
}

local ValidClasses = {
	StringValue = true,
	BoolValue = true,
	BrickColorValue = true,
	CFrameValue = true,
	Color3Value = true,
	IntValue = true,
	NumberValue = true,
	ObjectValue = true,
	Vector3Value = true,
	Vector2Value = true,
	FontValue = true,
}

local Methods = {}

function Methods:Destroy()
	if rawget(self, "_destroyed") then
		return
	end
	rawset(self, "_destroyed", true)
	rawset(self, "_data", nil)
	self.Changed:DisconnectAll()
	setmetatable(self, nil)
end

local ValueMeta = {}

ValueMeta.__index = function(self, key)
	local data = rawget(self, "_data")
	if data == nil then
		return nil
	end
	local v = data[key]
	if v ~= nil then
		return v
	end
	return Methods[key]
end

ValueMeta.__newindex = function(self, key, value)
	if rawget(self, "_destroyed") then
		return
	end
	if typeof(value) ~= rawget(self, "_type") then
		return
	end
	local data = rawget(self, "_data")
	if data[key] == value then
		return
	end
	data[key] = value
	self.Changed:Fire(key, value)
end

local ValueState = {}

function ValueState.new<T>(class: string, default: T?): ValueState<T>
	assert(ValidClasses[class], "Attempt to create OOP Value with invalid type")

	local value = default or DefaultValues[class]

	local instance = setmetatable({
		_data = { Value = value },
		Changed = CreateSignal(),
		_type = if value == nil then "Instance" else typeof(value),
		_destroyed = false,
	}, ValueMeta)

	table.insert(cleanTasks, instance)
	return (instance :: any) :: ValueState<T>
end

return ValueState