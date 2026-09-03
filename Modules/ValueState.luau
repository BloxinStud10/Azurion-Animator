--!strict
--!optimize 2
--!native

const global = shared or _G
local ccontainer = rawget(global, "Azurion")
if not ccontainer then
	repeat
		ccontainer = rawget(global, "Azurion")
		wait()
	until ccontainer
end

local cleanTasks = ccontainer.cleanTasks
local waitForModule = rawget(rawget(ccontainer, "functions"), "waitForModule")
const CreateSignal = waitForModule("Signal")

export type ValueObject<T> = {
	Value: T,
	Changed: any,
	Destroy: (self: ValueObject<T>) -> (),
}

local DefaultValues = {
	StringValue = "",
	BoolValue = false,
	BrickColorValue = BrickColor.new("Medium stone grey"),
	Vector3Value = vector.zero,
	CFrameValue = CFrame.identity,
	Color3Value = Color3.new(),
	IntValue = 0,
	NumberValue = 0,
	ObjectValue = nil,
	FontValue = Font.new("rbxasset://fonts/families/Legacy.json")
}

local ValidClasses = {}
for class in DefaultValues do
	ValidClasses[class] = true
end
ValidClasses.ObjectValue = true

local Methods = {}

function Methods:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	rawset(self, "_value", nil)
	self.Changed:DisconnectAll()
	setmetatable(self, nil)
end

local ValueMT = {}
ValueMT.__index = function(self, key)
	if key == "Value" then
		return rawget(self, "_value")
	end
	return Methods[key]
end

ValueMT.__newindex = function(self, key, value)
	if key ~= "Value" then
		rawset(self, key, value)
		return
	end
	if self._destroyed then
		return
	end
	if typeof(value) ~= self._type then
		error(`Expected type {self._type}, got {typeof(value)}`, 2)
	end
	if rawget(self, "_value") == value then
		return
	end
	rawset(self, "_value", value)
	self.Changed:Fire(value)
end

return function(class: string, default: T?): ValueObject<T>
	assert(ValidClasses[class], `Attempt to create OOP Value with invalid type: {tostring(class)}`)

	local value = default
	if value == nil and class ~= "ObjectValue" then
		value = DefaultValues[class]
	end

	local instance = setmetatable({
		Changed = CreateSignal(),
		_type = if value == nil then "Instance" else typeof(value),
		_destroyed = false,
		_value = value
	}, ValueMT)

	table.insert(cleanTasks, instance)
	return (instance :: any) :: ValueObject<T>
end
