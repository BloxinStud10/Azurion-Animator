--!optimize 2
--!native

const Node = {}

local NodeObject = {}
NodeObject.__index = NodeObject

local NodeTypes = {}

local IsNode = function(value)
	return getmetatable(value) == NodeObject
end

local RemoveChild = function(parent, child)
	for i = 1, #parent.Children do
		if parent.Children[i] == child then
			table.remove(parent.Children, i)
			return true
		end
	end

	return false
end

NodeObject.Add = function(self, children)
	local AddChild = function(child)
		if not IsNode(child) or child == self then
			return
		end

		if child.Parent == self then
			return child
		end

		if child.Parent then
			RemoveChild(child.Parent, child)
		end

		child.Parent = self
		table.insert(self.Children, child)

		return child
	end

	if IsNode(children) then
		return AddChild(children)
	end

	if type(children) ~= "table" then
		return
	end

	for _, child in children do
		AddChild(child)
	end

	return children
end

NodeObject.Remove = function(self, child)
	if not IsNode(child) then
		return
	end

	if RemoveChild(self, child) then
		child.Parent = nil
	end
end

NodeObject.Clear = function(self)
	for _, child in self.Children do
		child.Parent = nil
	end

	table.clear(self.Children)
end

NodeObject.Destroy = function(self)
	self:Clear()

	if self.Parent then
		RemoveChild(self.Parent, self)
		self.Parent = nil
	end

	self.Destroyed = true
	setmetatable(self, nil)
end

NodeObject.Find = function(self, name)
	for _, child in self.Children do
		if child.Name == name then
			return child
		end
	end
end

NodeObject.FindAll = function(self, name)
	local result = {}

	for _, child in self.Children do
		if child.Name == name then
			table.insert(result, child)
		end
	end

	return result
end

NodeObject.GetChildren = function(self)
	return self.Children
end

NodeObject.GetTypeInfo = function(self)
	return NodeTypes[self.Type]
end

NodeObject.IsExpandable = function(self)
	local info = NodeTypes[self.Type]
	return info and info.Expandable or false
end

NodeObject.IsAnimatable = function(self)
	local info = NodeTypes[self.Type]
	return info and info.Animatable or false
end

NodeObject.CanHide = function(self)
	local info = NodeTypes[self.Type]
	return info and info.CanHide or false
end

NodeObject.IsHidden = function(self)
	return self.Hidden == true
end

NodeObject.SetHidden = function(self, hidden)
	if self:CanHide() then
		self.Hidden = hidden == true
	end

	return self
end

NodeObject.SetDisabled = function(self, disabled)
	self.Disabled = disabled == true

	return self
end

function Node.DefineType(name, properties)
	if type(name) ~= "string" then
		error("Node type name must be a string")
	end

	if type(properties) ~= "table" then
		error("Node type properties must be a table")
	end

	NodeTypes[name] = properties

	return properties
end

function Node.GetType(name)
	return NodeTypes[name]
end

function Node.RemoveType(name)
	NodeTypes[name] = nil
end

function Node.new(name, nodeType)
	nodeType = nodeType or "Model"
	
	if not NodeTypes[nodeType] then
		error(`Invalid Node type: {nodeType}`)
	end

	local self = setmetatable({}, NodeObject)

	self.Name = name or randomstring()
	self.Type = nodeType

	self.Parent = nil
	self.Children = {}

	self.Hidden = false
	self.Disabled = false
	self.Destroyed = false

	return self
end

return Node
