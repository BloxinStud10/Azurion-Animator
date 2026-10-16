--!optimize 2
--!native

const typeof, assert = typeof, assert
const band, lshift, rshift = bit32.band, bit32.lshift, bit32.rshift
const buffer_create, buffer_copy, buffer_fromstring, buffer_tostring, buffer_len, buffer_readstring, buffer_writeu8, buffer_writeu16, buffer_readu8, buffer_readu16, buffer_readu32 = buffer.create, buffer.copy, buffer.fromstring, buffer.tostring, buffer.len, buffer.readstring, buffer.writeu8, buffer.writeu16, buffer.readu8, buffer.readu16, buffer.readu32
const slower = string.lower
const min, clamp, ceil, abs = math.min, math.clamp, math.ceil, math.abs

const EncodingService = game:GetService("EncodingService")
const Algorithm = Enum.CompressionAlgorithm.Zstd

-- https://github.com/RiskoZS/llz4
local llz4 = {} do
	local MIN_MATCH = 4
	local MIN_LENGTH = 13
	local MIN_TRAILING_LITERALS = 5
	local MISS_COUNTER_BITS = 6
	local HASH_SHIFT = 32 - 16
	local MAX_DISTANCE = 0xFFFF
	
	local COMPRESSION_GROWTH = 1 + 1/255
	local BUFFER_SIZE_PADDING = 16
	local DEFAULT_BUFFER_SIZE = 512 * 1024^1
	local DEFAULT_MAX_BUFFER_SIZE = 2^31
	
	local LIT_COUNT_BITS = 4
	local LIT_COUNT_MASK = lshift(1, LIT_COUNT_BITS) - 1
	local MATCH_LEN_BITS = 4
	local MATCH_LEN_MASK = lshift(1, MATCH_LEN_BITS) - 1
	
	const checkType = function(value, typ, argNum, funcName)
		local actual = typeof(value)
		assert(actual == typ, `bad argument #{argNum} to '{funcName}' ({typ} expected, got {actual})`)
	end
	
	const checkData = function(data, dataStart, dataLen, funcName)
		checkType(data, "buffer", 1, funcName)
		checkType(dataStart, "number", 2, funcName)
		checkType(dataLen, "number", 3, funcName)
		assert(dataStart >= 0, "dataStart cannot be negative")
		assert(dataLen >= 0, "dataLen cannot be negative")
		assert(dataStart + dataLen <= buffer_len(data), "data range not in buffer")
	end
	
	const checkAcceleration = function(acceleration, argNum, funcName)
		acceleration = acceleration or 1
		checkType(acceleration, "number", argNum, funcName)
		assert(acceleration >= 1 and acceleration % 1 == 0, "acceleration must be an integer >= 1")
		return acceleration
	end
	
	const expandBuffer = function(out, maxLen)
		local curLen = buffer_len(out)
		if curLen >= maxLen then
			return nil, "maximum decompressed length was exceeded"
		end
		local newLen = min(maxLen, curLen * 2)
		local newOut = buffer_create(newLen)
		buffer_copy(newOut, 0, out)
		return newOut, newLen
	end
	
	if lz4compress then
		llz4.compress = function(data: string?, dataStart, dataLen, acceleration, returnstring: boolean?)
			data = type(data) == "buffer" and buffer_tostring(data) or data
			local dat = lz4compress(data, dataStart, dataLen, acceleration)
			return returnstring and dat or buffer_fromstring(dat)
		end
	else
		const compressBuffer = function(data, dataStart, dataLen, acceleration)
			checkData(data, dataStart, dataLen, "compressBuffer")
			acceleration = checkAcceleration(acceleration, 4, "compressBuffer")
		
			local hashTable = {}
			local out, outNext = buffer_create(ceil(dataLen * COMPRESSION_GROWTH) + BUFFER_SIZE_PADDING), 0
		
			local pos = dataStart
			local nextUnencodedPos = pos
		
			if dataLen >= MIN_LENGTH then
				local stepAndMissCounterInit = lshift(acceleration, MISS_COUNTER_BITS)
				local stepAndMissCounter = stepAndMissCounterInit
		
				while pos + MIN_MATCH < dataLen - MIN_TRAILING_LITERALS do
					local sequence = buffer_readu32(data, pos)
					local hash = rshift(sequence * 2654435761, HASH_SHIFT)
					local matchPos = hashTable[hash]
					hashTable[hash] = pos
		
					if not matchPos or pos - matchPos > MAX_DISTANCE or buffer_readu32(data, matchPos) ~= sequence then
						pos += rshift(stepAndMissCounter, MISS_COUNTER_BITS)
						stepAndMissCounter = stepAndMissCounter + 1
						continue
					end
		
					stepAndMissCounter = stepAndMissCounterInit
					local literalCount = pos - nextUnencodedPos
					local matchOffset = pos - matchPos
		
					while literalCount > 0 and matchPos > 0 and buffer_readu8(data, pos - 1) == buffer_readu8(data, matchPos - 1) do
						literalCount = literalCount - 1
						pos = pos - 1
						matchPos = matchPos - 1
					end
		
					pos += MIN_MATCH
					matchPos = matchPos + MIN_MATCH
		
					local matchLength = pos
					while pos < dataLen - MIN_TRAILING_LITERALS and buffer_readu8(data, pos) == buffer_readu8(data, matchPos) do
						pos += 1
						matchPos = matchPos + 1
					end
					matchLength = pos - matchLength
		
					local literalCountHalf = (literalCount < LIT_COUNT_MASK) and literalCount or LIT_COUNT_MASK
					local matchLenHalf = (matchLength < MATCH_LEN_MASK) and matchLength or MATCH_LEN_MASK
					local token = lshift(literalCountHalf, MATCH_LEN_BITS) + matchLenHalf
					buffer_writeu8(out, outNext, token)
					outNext += 1
		
					local remaining = literalCount - LIT_COUNT_MASK
					while remaining >= 0xFF do
						buffer_writeu8(out, outNext, 0xFF)
						outNext += 1
						remaining = remaining - 0xFF
					end
					if remaining >= 0 then
						buffer_writeu8(out, outNext, remaining)
						outNext += 1
					end
		
					buffer_copy(out, outNext, data, nextUnencodedPos, literalCount)
					outNext += literalCount
		
					buffer_writeu16(out, outNext, matchOffset)
					outNext += 2
		
					remaining = matchLength - MATCH_LEN_MASK
					while remaining >= 0xFF do
						buffer_writeu8(out, outNext, 0xFF)
						outNext += 1
						remaining = remaining - 0xFF
					end
					if remaining >= 0 then
						buffer_writeu8(out, outNext, remaining)
						outNext += 1
					end
		
					nextUnencodedPos = pos
				end
			end
		
			local literalCount = dataLen - nextUnencodedPos
			local token = lshift((literalCount < LIT_COUNT_MASK) and literalCount or LIT_COUNT_MASK, MATCH_LEN_BITS)
			buffer_writeu8(out, outNext, token)
			outNext += 1
		
			local remaining = literalCount - LIT_COUNT_MASK
			while remaining >= 0xFF do
				buffer_writeu8(out, outNext, 0xFF)
				outNext += 1
				remaining = remaining - 0xFF
			end
			if remaining >= 0 then
				buffer_writeu8(out, outNext, remaining)
				outNext += 1
			end
		
			buffer_copy(out, outNext, data, nextUnencodedPos)
			outNext += (dataLen - nextUnencodedPos)
		
			return out, outNext
		end
		
		llz4.compress = function(data: string?, dataStart, dataLen, acceleration, returnstring: boolean?)
			if type(data) == "string" then
				checkType(data, "string", 1, "compressString")
				acceleration = checkAcceleration(acceleration, 2, "compressString")
				local buf, len = compressBuffer(buffer_fromstring(data), 0, #data, acceleration)
				return returnstring and buffer_tostring(buf) or buffer_readstring(buf, 0, len)
			else
				local buf, len = compressBuffer(data, dataStart, dataLen, acceleration)
				return returnstring and buffer_tostring(buf) or buffer_readstring(buf, 0, len)
			end
		end
	end
	
	if lz4decompress then
		llz4.decompress = function(data: string?, dataStart, dataLen, decompressedLen, returnstring: boolean?)
			data = type(data) == "buffer" and buffer_tostring(data) or data
			local dat = lz4decompress(data, dataStart, dataLen, decompressedLen)
			return returnstring and dat or buffer_fromstring(dat)
		end
	else
		const decompressBuffer = function(data, dataStart, dataLen, decompressedLen)
			checkData(data, dataStart, dataLen)
			decompressedLen = decompressedLen or -DEFAULT_MAX_BUFFER_SIZE
			checkType(decompressedLen, "number", 4, "decompressBuffer")
		
			local maxLen = abs(decompressedLen)
			local outLen = (decompressedLen >= 0) and decompressedLen or DEFAULT_BUFFER_SIZE
			local out, outNext = buffer_create(outLen), 0
		
			local pos = 0
			while pos < dataLen do
				local token = buffer_readu8(data, pos)
				pos += 1
		
				local literalCount = rshift(token, MATCH_LEN_BITS)
		
				if literalCount == LIT_COUNT_MASK then
					repeat
						local lenPart = buffer_readu8(data, pos)
						pos += 1
						literalCount = literalCount + lenPart
					until lenPart < 0xFF
				end
		
				while outNext + literalCount > outLen do
					out, outLen = assert(expandBuffer(out, maxLen))
				end
		
				buffer_copy(out, outNext, data, pos, literalCount)
				outNext += literalCount
				pos += literalCount
		
				if pos >= dataLen then
					break
				end
		
				local matchLength = band(token, MATCH_LEN_MASK)
				local matchOffset = buffer_readu16(data, pos)
				pos += 2
		
				if matchLength == MATCH_LEN_MASK then
					repeat
						local lenPart = buffer_readu8(data, pos)
						pos += 1
						matchLength += lenPart
					until lenPart < 0xFF
				end
		
				matchLength += MIN_MATCH
		
				while outNext + matchLength > outLen do
					out, outLen = assert(expandBuffer(out, maxLen))
				end
		
				while matchLength > matchOffset do
					buffer_copy(out, outNext, out, outNext - matchOffset, matchOffset)
					outNext += matchOffset
					matchLength = matchLength - matchOffset
				end
		
				buffer_copy(out, outNext, out, outNext - matchOffset, matchLength)
				outNext += matchLength
			end
		
			return out, outNext
		end
		
		llz4.decompress = function(data: string?, dataStart, dataLen, decompressedLen, returnstring: boolean?)
			if type(data) == "string" then
				checkType(data, "string", 1, "decompressString")
				decompressedLen = decompressedLen or -DEFAULT_MAX_BUFFER_SIZE
				checkType(decompressedLen, "number", 4, "decompressBuffer")
				local buf, len = decompressBuffer(buffer_fromstring(data), 0, #data)
				return returnstring and buffer_tostring(buf) or buffer_readstring(buf, 0, len)
			else
				local buf, len = decompressBuffer(data, dataStart, dataLen, decompressedLen)
				return returnstring and buffer_tostring(buf) or buffer_readstring(buf, 0, len)
			end
		end
	end
end

-- main thingy
local Module = {}
Module.LZ4Compress = llz4.compress
Module.LZ4Decompress = llz4.decompress
Module.ZSTDCompress = function(data: string?, level: number?, returnstring: boolean?)
	if zstdcompress then
		data = type(data) == "buffer" and buffer_tostring(data) or data
		local dat = zstdcompress(data, clamp(level or 1, -7, 22))
		return returnstring and dat or buffer_fromstring(dat)
	else
		data = type(data) == "string" and buffer_fromstring(data) or data
		local buf = EncodingService:CompressBuffer(data, Algorithm, clamp(level or 1, -7, 22))
		return returnstring and buffer_tostring(buf) or buf
	end
end
Module.ZSTDDecompress = function(data: string?, returnstring: boolean?)
	if zstddecompress then
		data = type(data) == "buffer" and buffer_tostring(data) or data
		local dat = zstddecompress(data)
		return returnstring and dat or buffer_fromstring(dat)
	else
		data = type(data) == "string" and buffer_fromstring(data) or data
		local buf = EncodingService:DecompressBuffer(data, Algorithm)
		return returnstring and buffer_tostring(buf) or buf
	end
end
Module.Base64Decode = function(data: string?, returnstring: boolean?)
	data = type(data) == "string" and buffer_fromstring(data) or data
	local buf = EncodingService:Base64Decode(data)
	return returnstring and buffer_tostring(buf) or buf
end
Module.Base64Encode = function(data: string?, returnstring: boolean?)
	data = type(data) == "string" and buffer_fromstring(data) or data
	local buf = EncodingService:Base64Encode(data)
	return returnstring and buffer_tostring(buf) or buf
end

return Module