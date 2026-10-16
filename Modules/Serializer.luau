--!optimize 2
--!native

const type = type
const typeof = typeof
const error = error
const pcall = pcall
const next = next
const tostring = tostring
const Enum = Enum

const table_create = table.create
const vector_create = vector.create
const Vector2_new = Vector2.new
const CFrame_new = CFrame.new
const Color3_new = Color3.new
const NumberRange_new = NumberRange.new
const ColorSequence_new = ColorSequence.new
const ColorSequenceKeypoint_new = ColorSequenceKeypoint.new
const NumberSequence_new = NumberSequence.new
const NumberSequenceKeypoint_new = NumberSequenceKeypoint.new
const UDim_new = UDim.new
const UDim2_new = UDim2.new

const buffer_create = buffer.create
const buffer_copy = buffer.copy
const buffer_len = buffer.len
const buffer_writeu8 = buffer.writeu8
const buffer_writeu32 = buffer.writeu32
const buffer_writei32 = buffer.writei32
const buffer_writef32 = buffer.writef32
const buffer_writef64 = buffer.writef64
const buffer_writestring = buffer.writestring
const buffer_readu8 = buffer.readu8
const buffer_readu32 = buffer.readu32
const buffer_readi32 = buffer.readi32
const buffer_readf32 = buffer.readf32
const buffer_readf64 = buffer.readf64
const buffer_readstring = buffer.readstring

const VERSION = 1
const MAX_DEPTH = 128

const TYPE_NIL = 0
const TYPE_FALSE = 1
const TYPE_TRUE = 2
const TYPE_NUMBER = 3
const TYPE_STRING = 4
const TYPE_TABLE = 5
const TYPE_VECTOR3 = 6
const TYPE_VECTOR2 = 7
const TYPE_CFRAME = 8
const TYPE_COLOR3 = 9
const TYPE_NUMBERRANGE = 10
const TYPE_ENUMITEM = 11
const TYPE_COLORSEQUENCE = 12
const TYPE_NUMBERSEQUENCE = 13
const TYPE_UDIM = 14
const TYPE_UDIM2 = 15
const TYPE_U8 = 16
const TYPE_I32 = 17
const TYPE_ARRAY = 18

--// Shared state
local buf = buffer_create(1024)
local pos = 0
local cap = 1024
local depth = 0

local rbuf
local rpos = 0

--// Writer
const Reserve = function(n)
	if pos + n > cap then
		repeat
			cap *= 2
		until cap >= pos + n
		const nb = buffer_create(cap)
		buffer_copy(nb, 0, buf, 0, pos)
		buf = nb
	end
end

--// Serialize
local SerializeValue

SerializeValue = function(value)
	const t = typeof(value)

	if t == "number" then
		if value % 1 == 0 and value >= -2147483648 and value <= 2147483647 then
			if value >= 0 and value <= 255 then
				Reserve(2)
				buffer_writeu8(buf, pos, TYPE_U8)
				buffer_writeu8(buf, pos + 1, value)
				pos += 2
			else
				Reserve(5)
				buffer_writeu8(buf, pos, TYPE_I32)
				buffer_writei32(buf, pos + 1, value)
				pos += 5
			end
		else
			Reserve(9)
			buffer_writeu8(buf, pos, TYPE_NUMBER)
			buffer_writef64(buf, pos + 1, value)
			pos += 9
		end
	elseif t == "string" then
		const len = #value
		Reserve(5 + len)
		buffer_writeu8(buf, pos, TYPE_STRING)
		buffer_writeu32(buf, pos + 1, len)
		buffer_writestring(buf, pos + 5, value)
		pos += 5 + len
	elseif t == "table" then
		depth += 1
		if depth > MAX_DEPTH then
			error("DataBuffer: max depth exceeded (cyclic table?)")
		end

		const n = #value
		local count = 0
		local isArray = n > 0
		for k in next, value do
			count += 1
			if isArray and (type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0) then
				isArray = false
			end
		end

		Reserve(5)
		if isArray and count == n then
			buffer_writeu8(buf, pos, TYPE_ARRAY)
			buffer_writeu32(buf, pos + 1, n)
			pos += 5
			for i = 1, n do
				SerializeValue(value[i])
			end
		else
			buffer_writeu8(buf, pos, TYPE_TABLE)
			buffer_writeu32(buf, pos + 1, count)
			pos += 5
			for k, v in next, value do
				SerializeValue(k)
				SerializeValue(v)
			end
		end
		depth -= 1
	elseif t == "boolean" then
		Reserve(1)
		buffer_writeu8(buf, pos, value and TYPE_TRUE or TYPE_FALSE)
		pos += 1
	elseif value == nil then
		Reserve(1)
		buffer_writeu8(buf, pos, TYPE_NIL)
		pos += 1
	elseif t == "Vector3" then
		Reserve(13)
		buffer_writeu8(buf, pos, TYPE_VECTOR3)
		buffer_writef32(buf, pos + 1, value.X)
		buffer_writef32(buf, pos + 5, value.Y)
		buffer_writef32(buf, pos + 9, value.Z)
		pos += 13
	elseif t == "Vector2" then
		Reserve(9)
		buffer_writeu8(buf, pos, TYPE_VECTOR2)
		buffer_writef32(buf, pos + 1, value.X)
		buffer_writef32(buf, pos + 5, value.Y)
		pos += 9
	elseif t == "CFrame" then
		const x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = value:GetComponents()
		Reserve(49)
		buffer_writeu8(buf, pos, TYPE_CFRAME)
		buffer_writef32(buf, pos + 1, x)
		buffer_writef32(buf, pos + 5, y)
		buffer_writef32(buf, pos + 9, z)
		buffer_writef32(buf, pos + 13, r00)
		buffer_writef32(buf, pos + 17, r01)
		buffer_writef32(buf, pos + 21, r02)
		buffer_writef32(buf, pos + 25, r10)
		buffer_writef32(buf, pos + 29, r11)
		buffer_writef32(buf, pos + 33, r12)
		buffer_writef32(buf, pos + 37, r20)
		buffer_writef32(buf, pos + 41, r21)
		buffer_writef32(buf, pos + 45, r22)
		pos += 49
	elseif t == "Color3" then
		Reserve(13)
		buffer_writeu8(buf, pos, TYPE_COLOR3)
		buffer_writef32(buf, pos + 1, value.R)
		buffer_writef32(buf, pos + 5, value.G)
		buffer_writef32(buf, pos + 9, value.B)
		pos += 13
	elseif t == "UDim2" then
		const ux = value.X
		const uy = value.Y
		Reserve(17)
		buffer_writeu8(buf, pos, TYPE_UDIM2)
		buffer_writef32(buf, pos + 1, ux.Scale)
		buffer_writei32(buf, pos + 5, ux.Offset)
		buffer_writef32(buf, pos + 9, uy.Scale)
		buffer_writei32(buf, pos + 13, uy.Offset)
		pos += 17
	elseif t == "UDim" then
		Reserve(9)
		buffer_writeu8(buf, pos, TYPE_UDIM)
		buffer_writef32(buf, pos + 1, value.Scale)
		buffer_writei32(buf, pos + 5, value.Offset)
		pos += 9
	elseif t == "NumberRange" then
		Reserve(9)
		buffer_writeu8(buf, pos, TYPE_NUMBERRANGE)
		buffer_writef32(buf, pos + 1, value.Min)
		buffer_writef32(buf, pos + 5, value.Max)
		pos += 9
	elseif t == "ColorSequence" then
		const keypoints = value.Keypoints
		const n = #keypoints
		Reserve(2 + n * 16)
		buffer_writeu8(buf, pos, TYPE_COLORSEQUENCE)
		buffer_writeu8(buf, pos + 1, n)
		pos += 2
		for i = 1, n do
			const kp = keypoints[i]
			const c = kp.Value
			buffer_writef32(buf, pos, kp.Time)
			buffer_writef32(buf, pos + 4, c.R)
			buffer_writef32(buf, pos + 8, c.G)
			buffer_writef32(buf, pos + 12, c.B)
			pos += 16
		end
	elseif t == "NumberSequence" then
		const keypoints = value.Keypoints
		const n = #keypoints
		Reserve(2 + n * 12)
		buffer_writeu8(buf, pos, TYPE_NUMBERSEQUENCE)
		buffer_writeu8(buf, pos + 1, n)
		pos += 2
		for i = 1, n do
			const kp = keypoints[i]
			buffer_writef32(buf, pos, kp.Time)
			buffer_writef32(buf, pos + 4, kp.Value)
			buffer_writef32(buf, pos + 8, kp.Envelope)
			pos += 12
		end
	elseif t == "EnumItem" then
		const name = tostring(value.EnumType)
		const len = #name
		Reserve(10 + len)
		buffer_writeu8(buf, pos, TYPE_ENUMITEM)
		buffer_writeu8(buf, pos + 1, len)
		buffer_writestring(buf, pos + 2, name)
		buffer_writeu32(buf, pos + 2 + len, value.Value)
		pos += 6 + len
	else
		error(`DataBuffer: unsupported type for serialization: {t}`)
	end
end

--// Deserialize
local DeserializeValue

const ReadString = function(len)
	const str = buffer_readstring(rbuf, rpos, len)
	rpos += len
	return str
end

DeserializeValue = function()
	const tag = buffer_readu8(rbuf, rpos)
	rpos += 1

	if tag == TYPE_U8 then
		const v = buffer_readu8(rbuf, rpos)
		rpos += 1
		return v
	elseif tag == TYPE_STRING then
		const len = buffer_readu32(rbuf, rpos)
		rpos += 4
		return ReadString(len)
	elseif tag == TYPE_I32 then
		const v = buffer_readi32(rbuf, rpos)
		rpos += 4
		return v
	elseif tag == TYPE_NUMBER then
		const v = buffer_readf64(rbuf, rpos)
		rpos += 8
		return v
	elseif tag == TYPE_ARRAY then
		const n = buffer_readu32(rbuf, rpos)
		rpos += 4
		if n > buffer_len(rbuf) - rpos then
			error("DataBuffer: corrupt array length")
		end
		depth += 1
		if depth > MAX_DEPTH then
			error("DataBuffer: max depth exceeded")
		end
		const tbl = table_create(n)
		for i = 1, n do
			tbl[i] = DeserializeValue()
		end
		depth -= 1
		return tbl
	elseif tag == TYPE_TABLE then
		const count = buffer_readu32(rbuf, rpos)
		rpos += 4
		if count > buffer_len(rbuf) - rpos then
			error("DataBuffer: corrupt table length")
		end
		depth += 1
		if depth > MAX_DEPTH then
			error("DataBuffer: max depth exceeded")
		end
		const tbl = {}
		for _ = 1, count do
			const key = DeserializeValue()
			tbl[key] = DeserializeValue()
		end
		depth -= 1
		return tbl
	elseif tag == TYPE_TRUE then
		return true
	elseif tag == TYPE_FALSE then
		return false
	elseif tag == TYPE_NIL then
		return nil
	elseif tag == TYPE_VECTOR3 then
		const x = buffer_readf32(rbuf, rpos)
		const y = buffer_readf32(rbuf, rpos + 4)
		const z = buffer_readf32(rbuf, rpos + 8)
		rpos += 12
		return vector_create(x, y, z)
	elseif tag == TYPE_VECTOR2 then
		const x = buffer_readf32(rbuf, rpos)
		const y = buffer_readf32(rbuf, rpos + 4)
		rpos += 8
		return Vector2_new(x, y)
	elseif tag == TYPE_CFRAME then
		const p = rpos
		const b = rbuf
		rpos += 48
		return CFrame_new(
			buffer_readf32(b, p), buffer_readf32(b, p + 4), buffer_readf32(b, p + 8),
			buffer_readf32(b, p + 12), buffer_readf32(b, p + 16), buffer_readf32(b, p + 20),
			buffer_readf32(b, p + 24), buffer_readf32(b, p + 28), buffer_readf32(b, p + 32),
			buffer_readf32(b, p + 36), buffer_readf32(b, p + 40), buffer_readf32(b, p + 44)
		)
	elseif tag == TYPE_COLOR3 then
		const r = buffer_readf32(rbuf, rpos)
		const g = buffer_readf32(rbuf, rpos + 4)
		const b = buffer_readf32(rbuf, rpos + 8)
		rpos += 12
		return Color3_new(r, g, b)
	elseif tag == TYPE_UDIM2 then
		const xs = buffer_readf32(rbuf, rpos)
		const xo = buffer_readi32(rbuf, rpos + 4)
		const ys = buffer_readf32(rbuf, rpos + 8)
		const yo = buffer_readi32(rbuf, rpos + 12)
		rpos += 16
		return UDim2_new(xs, xo, ys, yo)
	elseif tag == TYPE_UDIM then
		const scale = buffer_readf32(rbuf, rpos)
		const offset = buffer_readi32(rbuf, rpos + 4)
		rpos += 8
		return UDim_new(scale, offset)
	elseif tag == TYPE_NUMBERRANGE then
		const min = buffer_readf32(rbuf, rpos)
		const max = buffer_readf32(rbuf, rpos + 4)
		rpos += 8
		return NumberRange_new(min, max)
	elseif tag == TYPE_COLORSEQUENCE then
		const n = buffer_readu8(rbuf, rpos)
		rpos += 1
		const keypoints = table_create(n)
		for i = 1, n do
			const time = buffer_readf32(rbuf, rpos)
			const r = buffer_readf32(rbuf, rpos + 4)
			const g = buffer_readf32(rbuf, rpos + 8)
			const b = buffer_readf32(rbuf, rpos + 12)
			rpos += 16
			keypoints[i] = ColorSequenceKeypoint_new(time, Color3_new(r, g, b))
		end
		return ColorSequence_new(keypoints)
	elseif tag == TYPE_NUMBERSEQUENCE then
		const n = buffer_readu8(rbuf, rpos)
		rpos += 1
		const keypoints = table_create(n)
		for i = 1, n do
			const time = buffer_readf32(rbuf, rpos)
			const v = buffer_readf32(rbuf, rpos + 4)
			const envelope = buffer_readf32(rbuf, rpos + 8)
			rpos += 12
			keypoints[i] = NumberSequenceKeypoint_new(time, v, envelope)
		end
		return NumberSequence_new(keypoints)
	elseif tag == TYPE_ENUMITEM then
		const len = buffer_readu8(rbuf, rpos)
		rpos += 1
		const name = ReadString(len)
		const num = buffer_readu32(rbuf, rpos)
		rpos += 4
		return Enum[name]:FromValue(num)
	end
	error(`DataBuffer: unknown type tag encountered: {tag}`)
end

--// API
const Serialize = function(value)
	pos = 0
	depth = 0
	Reserve(1)
	buffer_writeu8(buf, 0, VERSION)
	pos = 1

	SerializeValue(value)

	const final = buffer_create(pos)
	buffer_copy(final, 0, buf, 0, pos)
	return final
end

const Deserialize = function(b)
	if buffer_readu8(b, 0) ~= VERSION then
		error("DataBuffer: unsupported format version")
	end
	rbuf = b
	rpos = 1
	depth = 0
	const result = DeserializeValue()
	rbuf = nil
	return result
end

return {
	Serialize = Serialize,
	Deserialize = Deserialize
}