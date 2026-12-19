--!strict
--!optimize 2
--!native

--[=[
	Universal KeyframeSequence Animator
	A custom animator that emulates Roblox animator but better

	Written by Epicatos :1
]=]

--// Types
export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Wait: (self: Signal<T...>) -> T...,
	Fire: (self: Signal<T...>, T...) -> (),
	DisconnectAll: (self: Signal<T...>) -> (),
	Destroy: (self: Signal<T...>) -> (),
}
export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type PoseData = {any}
export type MarkerData = {Name: string, Value: string}
export type KeyframeData = {
	Name: string?,
	Time: number,
	Poses: {PoseData},
	Markers: {MarkerData}?,
}
export type AnimationData = {
	Name: string,
	Loop: boolean,
	Priority: number,
	Length: number,
	Keyframes: {KeyframeData},
	Metadata: {KeyframeCount: number, TotalPoses: number}?,
}

type Ease = (number) -> number
type EasingSet = {In: Ease, Out: Ease, InOut: Ease, OutIn: Ease}

type TimelineEntry = {Time: number, CFrame: CFrame, Ease: Ease}
type JointTimeline = {
	Name: string,
	Part0: string?,
	Key: string,
	Timeline: {TimelineEntry},
	Index: number?,
	Version: number,
	MotorKey: string?,
}
type MarkerEntry = {Time: number, Name: string, Value: string}
type KeyframeEntry = {Time: number, Name: string}

export type AnimationTrack = {
	Animator: Animator,
	Name: string,
	Length: number,
	IsPlaying: boolean,
	Destroyed: boolean,
	Looped: boolean,
	Speed: number,
	TimePosition: number,
	Weight: number,
	WeightTarget: number,
	WeightCurrent: number,
	FadeTime: number,
	Priority: any,

	Stopped: Signal<()>,
	Ended: Signal<()>,
	DidLoop: Signal<()>,
	KeyframeReached: Signal<string>,

	Play: (self: AnimationTrack, fadeTime: number?, weight: number?, speed: number?) -> (),
	Stop: (self: AnimationTrack, fadeTime: number?) -> (),
	AdjustSpeed: (self: AnimationTrack, speed: number?) -> (),
	AdjustWeight: (self: AnimationTrack, weight: number?, fadeTime: number?) -> (),
	GetMarkerReachedSignal: (self: AnimationTrack, name: string) -> Signal<string>,
	GetTimeOfKeyframe: (self: AnimationTrack, keyframeName: string) -> number?,
	GetTimePosition: (self: AnimationTrack) -> number,
	SetTimePosition: (self: AnimationTrack, t: number) -> (),
	GetPoseAt: (self: AnimationTrack, t: number) -> {joints: {[string]: CFrame}, root: CFrame?},
	Destroy: (self: AnimationTrack) -> (),

	_step: (self: AnimationTrack, dt: number) -> (),
	_fireEvents: (self: AnimationTrack, from: number, to: number) -> (),
	_fadeStart: number,
	_fadeElapsed: number,
	_fadeTarget: number,
	_fadeDuration: number,
	_stopping: boolean,
	_sortPriority: number,
	_keyframes: {KeyframeData},
	_jointList: {JointTimeline},
	_rootTimeline: {TimelineEntry}?,
	_rootIndex: number?,
	_markers: {MarkerEntry},
	_keyframeEvents: {KeyframeEntry},
	_keyframeTimes: {[string]: number},
	_markerReachedSignals: {[string]: Signal<string>},
}

export type AnimatorConfig = {
	Rig: Instance?,
	Joints: {[any]: any}?,
	RootPart: BasePart?,
	ApplyRootMotion: boolean?,
}

export type Animator = {
	Rig: Instance?,
	RootPart: BasePart?,
	RootBaseCFrame: CFrame,
	Stepped: Signal<number>,
	AnimationPlayed: Signal<AnimationTrack>,

	LoadAnimation: (self: Animator, animationDataOrName: AnimationData | string) -> AnimationTrack,
	GetTracks: (self: Animator) -> {AnimationTrack},
	GetPlayingAnimationTracks: (self: Animator) -> {AnimationTrack},
	StopAllTracks: (self: Animator, fadeTime: number?) -> (),
	ResetRootBase: (self: Animator) -> (),
	Destroy: (self: Animator) -> (),

	_step: (self: Animator, dt: number) -> (),
	_options: AnimatorConfig,
	_destroyed: boolean,
	_applied: boolean,
	_tracks: {AnimationTrack},
	_motors: {[string]: any},
	_motorPart1: {[string]: string},
	_motorUsesTransform: {[string]: boolean},
	_motorRestC0: {[string]: CFrame},
	_motorVersion: number,
	_fallbackCache: {[string]: string | boolean},
	_joints: {[Instance]: boolean},
	_jointTrackers: {[Instance]: () -> ()},
	_connections: {RBXScriptConnection},
	_collection: any,
	_activeScratch: {AnimationTrack},
	_jointResultScratch: {[string]: CFrame},
	_groupPriorityScratch: {[string]: number},
	_groupCFrameScratch: {[string]: CFrame},
	_groupWeightScratch: {[string]: number},
	_lastClock: number,
	_preanimationConnection: RBXScriptConnection?,
}

--// Globals
const setmetatable = setmetatable
const tostring = tostring
const assert = assert
const Enum = Enum
const type = type
const typeof = typeof
const osclock = os.clock
const task_spawn = task.spawn
const coroutine_create = coroutine.create
const coroutine_resume = coroutine.resume
const coroutine_running = coroutine.running
const coroutine_yield = coroutine.yield
const coroutine_status = coroutine.status
const table_insert = table.insert
const table_remove = table.remove
const table_clear = table.clear
const table_sort = table.sort
const math_clamp = math.clamp
const math_ceil = math.ceil
const math_sin = math.sin
const math_cos = math.cos
const math_sqrt = math.sqrt
const math_exp = math.exp
const math_abs = math.abs
const math_lerp = math.lerp
const buffer_create = buffer.create
const buffer_copy = buffer.copy
const buffer_len = buffer.len
const buffer_tostring = buffer.tostring
const buffer_fromstring = buffer.fromstring
const buffer_writeu8 = buffer.writeu8
const buffer_writeu32 = buffer.writeu32
const buffer_writef64 = buffer.writef64
const buffer_writestring = buffer.writestring
const buffer_readu8 = buffer.readu8
const buffer_readu32 = buffer.readu32
const buffer_readf64 = buffer.readf64
const buffer_readstring = buffer.readstring

const CFrame_new = CFrame.new
const CFrame_identity = CFrame.identity
const vector_create = vector.create
const Color3_new = Color3.new

const CollectionService = game:GetService("CollectionService")
const RunService = game:GetService("RunService")
const PreAnimation = RunService.PreAnimation

const Lerp = CFrame_identity.Lerp

--// Signal
local threads: {thread} = {}

local reusableThreadCall = function(callback: (...any) -> (), thread: thread, ...: any)
	callback(...)
	table_insert(threads, thread)
end
local reusableThread = function()
	while true do
		reusableThreadCall(coroutine_yield())
	end
end

local link = function(signal: any, connection: any)
	local head = signal.Head
	connection.Previous = head
	if head then
		head.Next = connection
	else
		signal.Tail = connection
	end
	signal.Head = connection
end

local unlink = function(connection: any)
	local signal = connection.Signal
	local previous = connection.Previous
	local following = connection.Next
	if previous then
		previous.Next = following
	else
		signal.Tail = following
	end
	if following then
		following.Previous = previous
	else
		signal.Head = previous
	end
end

local disconnect = function(connection: any)
	if not connection.Connected then return end

	connection.Connected = false
	unlink(connection)
end

local Signal: any = {}
Signal.__index = Signal

Signal.Connect = function(signal: any, callback: (...any) -> ())
	local connection = {
		Signal = signal,
		Callback = callback,
		Connected = true,
		Disconnect = disconnect
	}
	link(signal, connection)
	return connection
end
Signal.Once = function(signal: any, callback: (...any) -> ())
	local connection: any
	connection = {
		Signal = signal,
		Connected = true,
		Disconnect = disconnect,

		Callback = function(...)
			if not connection.Connected then return end

			connection.Connected = false
			unlink(connection)
			callback(...)
		end
	}
	link(signal, connection)
	return connection
end
Signal.Wait = function(signal: any)
	local thread = coroutine_running()

	local connection: any
	connection = {
		Signal = signal,
		Connected = true,
		Disconnect = disconnect,

		Callback = function(...)
			if not connection.Connected then return end

			connection.Connected = false
			unlink(connection)

			if coroutine_status(thread) == "suspended" then
				task_spawn(thread, ...)
			end
		end
	}
	link(signal, connection)

	return coroutine_yield()
end

Signal.Fire = function(signal: any, ...: any)
	local connection = signal.Tail
	while connection do
		if connection.Connected then
			local length = #threads
			local thread: thread
			if length == 0 then
				thread = coroutine_create(reusableThread)
				coroutine_resume(thread)
			else
				thread = threads[length]
				threads[length] = nil :: any
			end
			task_spawn(thread, connection.Callback, thread, ...)
		end
		connection = connection.Next
	end
end

local clearConnections = function(signal: any)
	local connection = signal.Tail
	while connection do
		local nextConnection = connection.Next
		connection.Connected = false
		connection.Next = nil
		connection.Previous = nil
		connection = nextConnection
	end
	signal.Tail = nil
	signal.Head = nil
end

Signal.DisconnectAll = clearConnections
Signal.Destroy = function(signal: any)
	clearConnections(signal)
	setmetatable(signal, nil)
end

const CreateSignal = function(): any
	return setmetatable({}, Signal)
end

--// Binary Format
const TYPE_NIL = 0
const TYPE_FALSE = 1
const TYPE_TRUE = 2
const TYPE_NUMBER = 3
const TYPE_STRING = 4
const TYPE_TABLE = 5
const TYPE_VECTOR3 = 6
const TYPE_CFRAME = 7
const TYPE_ENUMITEM = 8
const TYPE_COLOR3 = 9

--// Deserializer
local Reader: any = {}
Reader.__index = Reader

const NewReader = function(buf: buffer): any
	return setmetatable({
		buf = buf,
		pos = 0
	}, Reader)
end

function Reader.ReadU8(self: any): number
	const value = buffer_readu8(self.buf, self.pos)
	self.pos += 1
	return value
end

function Reader.ReadU32(self: any): number
	const value = buffer_readu32(self.buf, self.pos)
	self.pos += 4
	return value
end

function Reader.ReadF64(self: any): number
	const value = buffer_readf64(self.buf, self.pos)
	self.pos += 8
	return value
end

function Reader.ReadString(self: any): string
	const len = self:ReadU32()
	const str = buffer_readstring(self.buf, self.pos, len)
	self.pos += len
	return str
end

local DeserializeValue: (R: any) -> any

const DeserializeTable = function(R: any): {[any]: any}
	const count = R:ReadU32()
	const tbl: {[any]: any} = {}

	for _ = 1, count do
		const key = DeserializeValue(R)
		const value = DeserializeValue(R)
		if key ~= nil then
			tbl[key] = value
		end
	end

	return tbl
end

DeserializeValue = function(R: any): any
	const tag = R:ReadU8()

	if tag == TYPE_NIL then
		return nil
	elseif tag == TYPE_FALSE then
		return false
	elseif tag == TYPE_TRUE then
		return true
	elseif tag == TYPE_NUMBER then
		return R:ReadF64()
	elseif tag == TYPE_STRING then
		return R:ReadString()
	elseif tag == TYPE_VECTOR3 then
		const x = R:ReadF64()
		const y = R:ReadF64()
		const z = R:ReadF64()
		return vector_create(x, y, z)
	elseif tag == TYPE_CFRAME then
		return CFrame_new(
			R:ReadF64(), R:ReadF64(), R:ReadF64(),
			R:ReadF64(), R:ReadF64(), R:ReadF64(),
			R:ReadF64(), R:ReadF64(), R:ReadF64(),
			R:ReadF64(), R:ReadF64(), R:ReadF64()
		)
	elseif tag == TYPE_ENUMITEM then
		const enumName = R:ReadString()
		const itemName = R:ReadString()
		return (Enum :: any)[enumName][itemName]
	elseif tag == TYPE_COLOR3 then
		const r = R:ReadF64()
		const g = R:ReadF64()
		const b = R:ReadF64()
		return Color3_new(r, g, b)
	elseif tag == TYPE_TABLE then
		return DeserializeTable(R)
	else
		error("DataBuffer: unknown type tag encountered: " .. tostring(tag))
	end
end

const Deserialize = function(buf: buffer | string): any
	local R = NewReader(if type(buf) == "string" then buffer_fromstring(buf) else buf)
	return DeserializeValue(R)
end

--// Serializer
local Writer: any = {}
Writer.__index = Writer

const NewWriter = function(): any
	return setmetatable({
		buf = buffer_create(256),
		pos = 0,
		cap = 256
	}, Writer)
end

function Writer.Ensure(self: any, extra: number)
	const needed = self.pos + extra
	if needed > self.cap then
		local cap = self.cap
		while cap < needed do
			cap *= 2
		end
		const newBuffer = buffer_create(cap)
		buffer_copy(newBuffer, 0, self.buf, 0, self.pos)
		self.buf = newBuffer
		self.cap = cap
	end
end

function Writer.WriteU8(self: any, value: number)
	self:Ensure(1)
	buffer_writeu8(self.buf, self.pos, value)
	self.pos += 1
end

function Writer.WriteU32(self: any, value: number)
	self:Ensure(4)
	buffer_writeu32(self.buf, self.pos, value)
	self.pos += 4
end

function Writer.WriteF64(self: any, value: number)
	self:Ensure(8)
	buffer_writef64(self.buf, self.pos, value)
	self.pos += 8
end

function Writer.WriteString(self: any, value: string)
	const len = #value
	self:WriteU32(len)
	self:Ensure(len)
	buffer_writestring(self.buf, self.pos, value)
	self.pos += len
end

const MAX_SERIALIZE_DEPTH = 64

local SerializeValue: (W: any, value: any, depth: number) -> ()

SerializeValue = function(W: any, value: any, depth: number)
	if value == nil then
		return W:WriteU8(TYPE_NIL)
	end

	const valueType = typeof(value)
	if valueType == "boolean" then
		W:WriteU8(if value then TYPE_TRUE else TYPE_FALSE)
	elseif valueType == "number" then
		W:WriteU8(TYPE_NUMBER)
		W:WriteF64(value)
	elseif valueType == "string" then
		W:WriteU8(TYPE_STRING)
		W:WriteString(value)
	elseif valueType == "Vector3" then
		W:WriteU8(TYPE_VECTOR3)
		W:WriteF64(value.X)
		W:WriteF64(value.Y)
		W:WriteF64(value.Z)
	elseif valueType == "CFrame" then
		W:WriteU8(TYPE_CFRAME)
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = value:GetComponents()
		W:WriteF64(x); W:WriteF64(y); W:WriteF64(z)
		W:WriteF64(r00); W:WriteF64(r01); W:WriteF64(r02)
		W:WriteF64(r10); W:WriteF64(r11); W:WriteF64(r12)
		W:WriteF64(r20); W:WriteF64(r21); W:WriteF64(r22)
	elseif valueType == "EnumItem" then
		W:WriteU8(TYPE_ENUMITEM)
		W:WriteString(tostring(value.EnumType))
		W:WriteString(value.Name)
	elseif valueType == "Color3" then
		W:WriteU8(TYPE_COLOR3)
		W:WriteF64(value.R)
		W:WriteF64(value.G)
		W:WriteF64(value.B)
	elseif valueType == "table" then
		if depth >= MAX_SERIALIZE_DEPTH then
			error("Serialize: table is nested too deeply (or contains a cycle)")
		end

		local count = 0
		for _ in value do
			count += 1
		end

		W:WriteU8(TYPE_TABLE)
		W:WriteU32(count)
		for key, item in value do
			SerializeValue(W, key, depth + 1)
			SerializeValue(W, item, depth + 1)
		end
	else
		error(`Serialize: unsupported type "{valueType}"`)
	end
end

const Serialize = function(value: any): buffer
	const W = NewWriter()
	SerializeValue(W, value, 0)

	const result = buffer_create(W.pos)
	buffer_copy(result, 0, W.buf, 0, W.pos)
	return result
end

--// Keyframe Extractor
const AnimationPriority = Enum.AnimationPriority

const GetPriorityValue = function(priority: any): number
	if type(priority) == "number" then
		return priority
	end
	if typeof(priority) == "EnumItem" and priority.EnumType == AnimationPriority then
		return priority.Value
	end
	return 0
end

const GetAncestorKeyframe = function(Instance: Instance): Instance?
	local Current = Instance.Parent
	while Current and not Current:IsA("Keyframe") do
		Current = Current.Parent
	end
	return Current
end

const JointKey = function(Part0Name: string?, Part1Name: string): string
	return (Part0Name or "") .. ">" .. Part1Name
end

const SortByTime = function(a: any, b: any): boolean
	return a.Time < b.Time
end

const CollectCurveTimes = function(Curve: any, Times: {[number]: boolean}, SampleRate: number, SubdivideLinear: boolean)
	for _, FloatCurve in {Curve:X(), Curve:Y(), Curve:Z()} do
		const Keys: {any} = FloatCurve:GetKeys()
		table_sort(Keys, SortByTime)

		for Index, Key in Keys do
			Times[Key.Time] = true

			const Next = Keys[Index + 1]
			if not Next then
				continue
			end

			const Span = Next.Time - Key.Time
			const Mode = Key.Interpolation
			if Mode == Enum.KeyInterpolationMode.Constant then
				if Span > 0.002 then
					Times[Next.Time - 0.001] = true
				end
			elseif SampleRate > 0 and (Mode == Enum.KeyInterpolationMode.Cubic or SubdivideLinear) then
				const Steps = math_ceil(Span * SampleRate)
				for Step = 1, Steps - 1 do
					Times[Key.Time + Span * Step / Steps] = true
				end
			end
		end
	end
end

const BuildMetadata = function(AnimationData: AnimationData)
	local TotalPoses = 0
	for _, Keyframe in AnimationData.Keyframes do
		TotalPoses += #Keyframe.Poses
	end
	AnimationData.Metadata = {
		KeyframeCount = #AnimationData.Keyframes,
		TotalPoses = TotalPoses
	}
end

const Extract = function(Name: string, Sequence: any, IncludeMetadata: boolean?, CurveSampleRate: number?): AnimationData
	assert(Sequence, "Attempt to get Animation Data from invalid Animation")

	local AnimationData: AnimationData = {
		Name = Name,
		Loop = Sequence.Loop,
		Priority = GetPriorityValue(Sequence.Priority),
		Length = 0,
		Keyframes = {}
	}

	if Sequence:IsA("KeyframeSequence") then
		local MaxTime = 0
		local KeyframeLookup: {[Instance]: KeyframeData} = {}
		for _, KeyframeInstance in Sequence:QueryDescendants(">Keyframe") do
			local Time = KeyframeInstance.Time
			if Time > MaxTime then
				MaxTime = Time
			end

			local KeyframeData: KeyframeData = {
				Name = KeyframeInstance.Name,
				Time = Time,
				Poses = {}
			}

			local Markers = KeyframeInstance:QueryDescendants(">KeyframeMarker")
			if #Markers > 0 then
				local MarkerList: {MarkerData} = {}
				for _, Marker in Markers do
					table_insert(MarkerList, {Name = Marker.Name, Value = Marker.Value})
				end
				KeyframeData.Markers = MarkerList
			end

			KeyframeLookup[KeyframeInstance] = KeyframeData
			table_insert(AnimationData.Keyframes, KeyframeData)
		end

		for _, Pose in Sequence:QueryDescendants("Pose") do
			local KeyframeInstance = GetAncestorKeyframe(Pose)
			local KeyframeData = KeyframeInstance and KeyframeLookup[KeyframeInstance]
			if not KeyframeData then
				continue
			end

			local ParentPose = Pose.Parent
			local Part0Name = ParentPose:IsA("Pose") and ParentPose.Name or nil

			local PoseTable: PoseData = {Part0Name, Pose.Name, Pose.CFrame}
			local EasingStyle, EasingDirection = Pose.EasingStyle.Name, Pose.EasingDirection.Name
			if EasingStyle ~= "Linear" then PoseTable[4] = EasingStyle end
			if EasingDirection ~= "In" then PoseTable[5] = EasingDirection end

			table_insert(KeyframeData.Poses, PoseTable)
		end

		table_sort(AnimationData.Keyframes, SortByTime)

		AnimationData.Length = MaxTime
	elseif Sequence:IsA("CurveAnimation") then
		local SampleRate = CurveSampleRate or 30
		local MaxTime = 0
		local KeyframeMap: {[number]: KeyframeData} = {}

		for _, Track in Sequence:QueryDescendants("Folder") do
			local PositionCurve = Track:FindFirstChildOfClass("Vector3Curve")
			local RotationCurve = Track:FindFirstChildOfClass("EulerRotationCurve")
			if not PositionCurve and not RotationCurve then
				continue
			end

			local Times: {[number]: boolean} = {}
			if PositionCurve then
				CollectCurveTimes(PositionCurve, Times, SampleRate, false)
			end
			if RotationCurve then
				CollectCurveTimes(RotationCurve, Times, SampleRate, true)
			end

			local ParentTrack = Track.Parent
			local Part0Name = ParentTrack ~= Sequence and ParentTrack.Name or nil
			local Part1Name = Track.Name

			for Time in Times do
				local CFrameValue: CFrame = RotationCurve and RotationCurve:GetRotationAtTime(Time) or CFrame_identity
				if PositionCurve then
					local Value = PositionCurve:GetValueAtTime(Time)
					CFrameValue += vector_create(Value[1] or 0, Value[2] or 0, Value[3] or 0)
				end

				local Keyframe = KeyframeMap[Time]
				if not Keyframe then
					Keyframe = {Time = Time, Poses = {}}
					KeyframeMap[Time] = Keyframe
				end
				table_insert(Keyframe.Poses, {Part0Name, Part1Name, CFrameValue})

				if Time > MaxTime then
					MaxTime = Time
				end
			end
		end

		local SortedTimes: {number} = {}
		for Time in KeyframeMap do
			table_insert(SortedTimes, Time)
		end
		table_sort(SortedTimes)

		for _, Time in SortedTimes do
			table_insert(AnimationData.Keyframes, KeyframeMap[Time])
		end

		AnimationData.Length = MaxTime
	end

	if IncludeMetadata then
		BuildMetadata(AnimationData)
	end

	return AnimationData
end

--// Easing Functions
const Linear: Ease = function(T: number): number
	return T
end

const Bezier = function(X1: number, Y1: number, X2: number, Y2: number): Ease
	if not (X1 and Y1 and X2 and Y2) then
		error("Need 4 numbers to construct a Bezier curve", 0)
	end

	if not (0 <= X1 and X1 <= 1 and 0 <= X2 and X2 <= 1) then
		error("The x values must be within range [0, 1]", 0)
	end

	if X1 == Y1 and X2 == Y2 then
		return Linear
	end

	const A = 1 - 3 * X2 + 3 * X1
	const B = 3 * X2 - 6 * X1
	const C = 3 * X1
	const Ay = 1 - 3 * Y2 + 3 * Y1
	const By = 3 * Y2 - 6 * Y1
	const Cy = 3 * Y1

	const Samples: {number} = {}
	for Index = 0, 10 do
		const t = Index / 10
		Samples[Index + 1] = ((A * t + B) * t + C) * t
	end

	return function(T: number): number
		if T <= 0 then
			return 0
		elseif T >= 1 then
			return 1
		end

		local IntervalStart = 0
		local Sample = 2

		while Sample ~= 11 and Samples[Sample] <= T do
			IntervalStart += 0.1
			Sample += 1
		end
		Sample -= 1

		local Span = Samples[Sample + 1] - Samples[Sample]
		local Guess = IntervalStart + (if Span > 0 then (T - Samples[Sample]) / Span else 0) / 10
		local InitialSlope = (3 * A * Guess + 2 * B) * Guess + C

		if InitialSlope >= 0.001 then
			for _ = 1, 4 do
				local Slope = (3 * A * Guess + 2 * B) * Guess + C
				if Slope == 0 then
					break
				end
				Guess -= (((A * Guess + B) * Guess + C) * Guess - T) / Slope
			end
		elseif InitialSlope ~= 0 then
			local Low, High = IntervalStart, IntervalStart + 0.1
			local CurrentX
			local Iteration = 0
			repeat
				Guess = Low + (High - Low) / 2
				CurrentX = ((A * Guess + B) * Guess + C) * Guess - T
				if CurrentX > 0 then
					High = Guess
				else
					Low = Guess
				end
				Iteration += 1
			until math_abs(CurrentX) <= 0.0000001 or Iteration >= 10
		end

		return ((Ay * Guess + By) * Guess + Cy) * Guess
	end
end

const PI = 3.141592653589793
const HALF_PI = PI/2

const RevBack: Ease = function(T: number): number
	T = 1 - T
	return 1 - (math_sin(T*HALF_PI) + (math_sin(T*PI)*(math_cos(T*PI) + 1)/2))
end

-- @specs https://material.io/guidelines/motion/duration-easing.html#duration-easing-natural-easing-curves
const Sharp = Bezier(0.4, 0, 0.6, 1)
const Standard = Bezier(0.4, 0, 0.2, 1) -- used for moving.
const Acceleration = Bezier(0.4, 0, 1, 1) -- used for exiting.
const Deceleration = Bezier(0, 0, 0.2, 1) -- used for entering.

-- @specs https://developer.microsoft.com/en-us/fabric#/styles/web/motion#basic-animations
const FabricStandard = Bezier(0.8, 0, 0.2, 1) -- used for moving.
const FabricAccelerate = Bezier(0.9, 0.1, 1, 0.2) -- used for exiting.
const FabricDecelerate = Bezier(0.1, 0.9, 0.2, 1) -- used for entering.

-- @specs https://docs.microsoft.com/en-us/windows/uwp/design/motion/timing-and-easing
const UWPAccelerate = Bezier(0.7, 0, 1, 0.5)

const StandardProductive = Bezier(0.2, 0, 0.38, 0.9)
const StandardExpressive = Bezier(0.4, 0.14, 0.3, 1)

const EntranceProductive = Bezier(0, 0, 0.38, 0.9)
const EntranceExpressive = Bezier(0, 0, 0.3, 1)

const ExitProductive = Bezier(0.2, 0, 1, 0.9)
const ExitExpressive = Bezier(0.4, 0.14, 1, 1)

-- @specs https://design.firefox.com/photon/motion/duration-and-easing.html
const MozillaCurve = Bezier(0.07, 0.95, 0, 1)

const Smooth: Ease = function(T: number): number
	return T*T*(3 - 2*T)
end

const Smoother: Ease = function(T: number): number
	return T*T*T*(T*(6*T - 15) + 10)
end

const RidiculousWiggle: Ease = function(T: number): number
	return math_sin(math_sin(T*PI)*HALF_PI)
end

const Spring: Ease = function(T: number): number
	return 1 + (-math_exp(-6.9*T)*math_cos(-20.106192982975*T))
end

const SoftSpring: Ease = function(T: number): number
	return 1 + (-math_exp(-7.5*T)*math_cos(-10.053096491487*T))
end

const OutBounce: Ease = function(T: number): number
	if T < 0.36363636363636 then
		return 7.5625*T*T
	elseif T < 0.72727272727273 then
		return 3 + T*(11*T - 12)*0.6875
	elseif T < 0.90909090909091 then
		return 6 + T*(11*T - 18)*0.6875
	else
		return 7.875 + T*(11*T - 21)*0.6875
	end
end

const InBounce: Ease = function(T: number): number
	if T > 0.63636363636364 then
		T -= 1
		return 1 - T*T*7.5625
	elseif T > 0.272727272727273 then
		return (11*T - 7)*(11*T - 3)/-16
	elseif T > 0.090909090909091 then
		return (11*(4 - 11*T)*T - 3)/16
	else
		return T*(11*T - 1)*-0.6875
	end
end

const Same = function(f: Ease): EasingSet
	return {In = f, Out = f, InOut = f, OutIn = f}
end

const TweenFunctions: {[string]: EasingSet} = {
	Linear = Same(Linear),
	Smooth = Same(Smooth),
	Smoother = Same(Smoother),
	RidiculousWiggle = Same(RidiculousWiggle),
	RevBack = Same(RevBack),
	Spring = Same(Spring),
	SoftSpring = Same(SoftSpring),
	Sharp = Same(Sharp),
	Acceleration = Same(Acceleration),
	Standard = Same(Standard),
	Deceleration = Same(Deceleration),
	FabricStandard = Same(FabricStandard),
	FabricAccelerate = Same(FabricAccelerate),
	FabricDecelerate = Same(FabricDecelerate),
	UWPAccelerate = Same(UWPAccelerate),
	StandardProductive = Same(StandardProductive),
	StandardExpressive = Same(StandardExpressive),
	EntranceProductive = Same(EntranceProductive),
	EntranceExpressive = Same(EntranceExpressive),
	ExitProductive = Same(ExitProductive),
	ExitExpressive = Same(ExitExpressive),
	MozillaCurve = Same(MozillaCurve),

	Constant = {
		In = function(T: number): number
			return if T >= 1 then 1 else 0
		end,
		Out = function(T: number): number
			return if T > 0 then 1 else 0
		end,
		InOut = function(T: number): number
			return if T >= 0.5 then 1 else 0
		end,
		OutIn = function(T: number): number
			return if T < 0.5 then 1 else 0
		end,
	},

	Quad = {
		In = function(T: number): number
			return T*T
		end,
		Out = function(T: number): number
			return T*(2 - T)
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return 2*T*T
			else
				return 2*(2 - T)*T - 1
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T *= 2
				return T*(2 - T)/2
			else
				T = T*2 - 1
				return T*T / 2 + 0.5
			end
		end,
	},

	Cubic = {
		In = function(T: number): number
			return T*T*T
		end,
		Out = function(T: number): number
			T -= 1
			return 1 - T*T*T
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return 4*T*T*T
			else
				T -= 1
				return 1 + 4*T*T*T
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T = 1 - T*2
				return (1 - T*T*T) / 2
			else
				T = T*2 - 1
				return T*T*T / 2 + 0.5
			end
		end,
	},

	Quart = {
		In = function(T: number): number
			return T*T*T*T
		end,
		Out = function(T: number): number
			T -= 1
			return 1 - T*T*T*T
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				T *= T
				return 8*T*T
			else
				T -= 1
				return 1 - 8*T*T*T*T
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T = T*2 - 1
				return (1 - T*T*T*T)/2
			else
				T = T*2 - 1
				return T*T*T*T / 2 + 0.5
			end
		end,
	},

	Quint = {
		In = function(T: number): number
			return T*T*T*T*T
		end,
		Out = function(T: number): number
			T -= 1
			return T*T*T*T*T + 1
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return 16*T*T*T*T*T
			else
				T -= 1
				return 16*T*T*T*T*T + 1
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T = T*2 - 1
				return (T*T*T*T*T + 1)/2
			else
				T = T*2 - 1
				return T*T*T*T*T / 2 + 0.5
			end
		end,
	},

	Back = {
		In = function(T: number): number
			return T*T*(3*T - 2)
		end,
		Out = function(T: number): number
			local TSubOne = T - 1
			return TSubOne*TSubOne*(T*2 + TSubOne) + 1
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return 2*T*T*(2*3*T - 2)
			else
				return 1 + 2*(T - 1)*(T - 1)*(2*3*T - 2 - 2)
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T *= 2
				local TSubOne = T - 1
				return (TSubOne*TSubOne*(T*2 + TSubOne) + 1)/2
			else
				T = T*2 - 1
				return T*T*(3*T - 2)/2 + 0.5
			end
		end,
	},

	Sine = {
		In = function(T: number): number
			return 1 - math_cos(T*HALF_PI)
		end,
		Out = function(T: number): number
			return math_sin(T*HALF_PI)
		end,
		InOut = function(T: number): number
			return (1 - math_cos(PI*T))/2
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				return math_sin(T*PI)/2
			else
				return (1 - math_cos((T*2 - 1)*HALF_PI))/2 + 0.5
			end
		end,
	},

	Bounce = {
		In = InBounce,
		Out = OutBounce,
		InOut = function(T: number): number
			if T < 0.5 then
				return InBounce(2*T)/2
			else
				return OutBounce(2*T - 1)/2 + 0.5
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				return OutBounce(2*T)/2
			else
				return InBounce(2*T - 1)/2 + 0.5
			end
		end,
	},

	Elastic = {
		In = function(T: number): number
			return math_exp((T*0.96380736418812 - 1)*8)*T*0.96380736418812*math_sin(4*T*0.96380736418812)*1.8752275007429
		end,
		Out = function(T: number): number
			return 1 + (math_exp(8*(0.96380736418812 - 0.96380736418812*T - 1))*0.96380736418812*(T - 1)*math_sin(4*0.96380736418812*(1 - T)))*1.8752275007429
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return (math_exp(8*(2*0.96380736418812*T - 1))*0.96380736418812*T*math_sin(7.71045891350496*T))*1.8752275007429
			else
				return 1 + (math_exp(8*(0.96380736418812*(2 - 2*T) - 1))*0.96380736418812*(T - 1)*math_sin(3.85522945675248*(2 - 2*T)))*1.8752275007429
			end
		end,
		OutIn = function(T: number): number
			-- This isn't actually correct, but it is close enough.
			if T < 0.5 then
				T *= 2
				return (1 + (math_exp(8*(0.96380736418812 - 0.96380736418812*T - 1))*0.96380736418812*(T - 1)*math_sin(3.85522945675248*(1 - T)))*1.8752275007429)/2
			else
				T = T*2 - 1
				return (math_exp((T*0.96380736418812 - 1)*8)*T*0.96380736418812*math_sin(4*T*0.96380736418812)*1.8752275007429)/2 + 0.5
			end
		end,
	},

	Expo = {
		In = function(T: number): number
			return T*T*math_exp(4*(T - 1))
		end,
		Out = function(T: number): number
			return 1 - (1 - T)*(1 - T)/math_exp(4*T)
		end,
		InOut = function(T: number): number
			if T < 0.5 then
				return 2*T*T*math_exp(4*(2*T - 1))
			else
				return 1 - 2*(T - 1)*(T - 1)*math_exp(4*(1 - 2*T))
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T *= 2
				return (1 - (1 - T)*(1 - T)/math_exp(4*T))/2
			else
				T = T*2 - 1
				return (T*T*math_exp(4*(T - 1)))/2 + 0.5
			end
		end,
	},

	Circ = {
		In = function(T: number): number
			return -(math_sqrt(1 - T*T) - 1)
		end,
		Out = function(T: number): number
			T -= 1
			return math_sqrt(1 - T*T)
		end,
		InOut = function(T: number): number
			T *= 2
			if T < 1 then
				return -(math_sqrt(1 - T*T) - 1)/2
			else
				T -= 2
				return (math_sqrt(1 - T*T) + 1)/2
			end
		end,
		OutIn = function(T: number): number
			if T < 0.5 then
				T = T*2 - 1
				return math_sqrt(1 - T*T)/2
			else
				T = T*2 - 1
				return (-(math_sqrt(1 - T*T) - 1))/2 + 0.5
			end
		end,
	},
}
TweenFunctions.CubicV2 = TweenFunctions.Cubic

const Evaluate = function(Points: {{number}}, T: number): number
	if T <= Points[1][1] then
		return Points[1][2]
	end

	for i = 1, #Points - 1 do
		local a = Points[i]
		local b = Points[i + 1]

		if T >= a[1] and T <= b[1] then
			local span = b[1] - a[1]
			if span <= 0 then
				return b[2]
			end
			return math_lerp(a[2], b[2], (T - a[1]) / span)
		end
	end

	return Points[#Points][2]
end

const NewEasing = function(Name: string, Points: {{number}}): EasingSet
	local EasingTable = TweenFunctions[Name]
	if not EasingTable then
		table_sort(Points, function(a, b)
			return a[1] < b[1]
		end)
		EasingTable = {
			In = function(T: number): number
				return Evaluate(Points, T)
			end,
			Out = function(T: number): number
				return 1 - Evaluate(Points, 1 - T)
			end,
			InOut = function(T: number): number
				if T < 0.5 then
					return Evaluate(Points, T * 2) / 2
				else
					return 1 - Evaluate(Points, (1 - T) * 2) / 2
				end
			end,
			OutIn = function(T: number): number
				if T < 0.5 then
					return (1 - Evaluate(Points, 1 - T * 2)) / 2
				else
					return 0.5 + Evaluate(Points, (T - 0.5) * 2) / 2
				end
			end
		}
		TweenFunctions[Name] = EasingTable
	end
	return EasingTable
end

--// Timeline sampling
local findTimelineIndex = function(timeline: {TimelineEntry}, count: number, cached: number?, t: number): number
	if t <= timeline[1].Time then
		return 1
	end
	if t >= timeline[count].Time then
		return count
	end

	if cached and cached < count and timeline[cached].Time <= t then
		if timeline[cached + 1].Time > t then
			return cached
		end
		local after = timeline[cached + 2]
		if after and after.Time > t then
			return cached + 1
		end
	end

	local lo, hi = 1, count
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if timeline[mid].Time <= t then
			lo = mid
		else
			hi = mid - 1
		end
	end
	return lo
end

local sampleTimeline = function(timeline: {TimelineEntry}, cached: number?, t: number): (CFrame, number)
	local index = findTimelineIndex(timeline, #timeline, cached, t)
	local current = timeline[index]
	local following = timeline[index + 1]
	if not following then
		return current.CFrame, index
	end

	local span = following.Time - current.Time
	if span <= 0 then
		return current.CFrame, index
	end

	local alpha = (t - current.Time) / span
	alpha = if alpha < 0 then 0 elseif alpha > 1 then 1 else alpha
	return Lerp(current.CFrame, following.CFrame, current.Ease(alpha)), index
end

local ensureSorted = function(list: {{Time: number}})
	for i = 2, #list do
		if list[i].Time < list[i - 1].Time then
			table_sort(list, SortByTime)
			return
		end
	end
end

--// AnimationTrack //
local AnimationTrack: any = {}
AnimationTrack.__index = AnimationTrack

AnimationTrack.AdjustSpeed = function(self: AnimationTrack, speed: number?)
	self.Speed = speed or 1
end

AnimationTrack.AdjustWeight = function(self: AnimationTrack, weight: number?, fadeTime: number?)
	local targetWeight = weight or 1
	local fade = fadeTime or 0.100000001

	self.Weight = targetWeight
	self.WeightTarget = targetWeight
	self.FadeTime = fade

	if self._stopping then
		return
	end

	self._fadeStart = self.WeightCurrent
	self._fadeElapsed = 0
	self._fadeTarget = targetWeight
	self._fadeDuration = fade
	if fade <= 0 then
		self.WeightCurrent = targetWeight
	end
end

AnimationTrack.GetMarkerReachedSignal = function(self: AnimationTrack, name: string): Signal<string>
	local Event = self._markerReachedSignals[name]
	if not Event then
		Event = CreateSignal()
		self._markerReachedSignals[name] = Event
	end
	return Event
end

AnimationTrack.GetTimeOfKeyframe = function(self: AnimationTrack, keyframeName: string): number?
	return self._keyframeTimes[keyframeName] or warn("Could not find a keyframe by that name!")
end

AnimationTrack._fireEvents = function(self: AnimationTrack, from: number, to: number)
	local markers = self._markers
	local signals = self._markerReachedSignals
	for i = 1, #markers do
		local marker = markers[i]
		local time = marker.Time
		if time > to then
			break
		end
		if time > from then
			local signal = signals[marker.Name]
			if signal then
				signal:Fire(marker.Value)
			end
		end
	end

	local keyframes = self._keyframeEvents
	for i = 1, #keyframes do
		local keyframe = keyframes[i]
		local time = keyframe.Time
		if time > to then
			break
		end
		if time > from then
			self.KeyframeReached:Fire(keyframe.Name)
		end
	end
end

AnimationTrack.GetPoseAt = function(self: AnimationTrack, t: number): {joints: {[string]: CFrame}, root: CFrame?}
	local joints: {[string]: CFrame} = {}

	for _, joint in self._jointList do
		local cframe, index = sampleTimeline(joint.Timeline, joint.Index, t)
		joint.Index = index
		joints[joint.Key] = cframe
	end

	local root: CFrame? = nil
	local rootTimeline = self._rootTimeline
	if rootTimeline then
		local rootCFrame, rootIndex = sampleTimeline(rootTimeline, self._rootIndex, t)
		self._rootIndex = rootIndex
		root = rootCFrame
	end

	return {joints = joints, root = root}
end

AnimationTrack._step = function(self: AnimationTrack, dt: number)
	if self._fadeDuration <= 0 then
		self.WeightCurrent = self._fadeTarget
	else
		self._fadeElapsed += dt
		local alpha = math_clamp(self._fadeElapsed / self._fadeDuration, 0, 1)
		self.WeightCurrent = math_lerp(self._fadeStart, self._fadeTarget, alpha)
		if alpha >= 1 then
			self.WeightCurrent = self._fadeTarget
			self._fadeDuration = 0
		end
	end

	local speed = self.Speed
	local length = self.Length
	local previous = self.TimePosition
	local current = previous + dt * speed
	local hasEvents = #self._markers > 0 or #self._keyframeEvents > 0
	local ended = false

	if speed > 0 and current >= length then
		if self.Looped and length > 0 then
			if hasEvents then
				self:_fireEvents(previous, length)
			end
			current %= length
			if hasEvents then
				self:_fireEvents(-1, current)
			end
			self.TimePosition = current
			self.DidLoop:Fire()
		else
			if hasEvents then
				self:_fireEvents(previous, length)
			end
			self.TimePosition = length
			ended = true
		end
	elseif speed < 0 and current < 0 then
		if self.Looped and length > 0 then
			self.TimePosition = current % length
			self.DidLoop:Fire()
		else
			self.TimePosition = 0
			ended = true
		end
	else
		if hasEvents and speed > 0 then
			self:_fireEvents(previous, current)
		end
		self.TimePosition = current
	end

	if ended and not self._stopping then
		self._stopping = true
		self._fadeStart = self.WeightCurrent
		self._fadeElapsed = 0
		self._fadeTarget = 0
		self._fadeDuration = if self.FadeTime > 0 then self.FadeTime else 0.15
	end

	if self._stopping and self.WeightCurrent <= 0 then
		self.IsPlaying = false
		self._stopping = false
		self.TimePosition = 0
		self.Stopped:Fire()
		self.Ended:Fire()
	end
end

AnimationTrack.Play = function(self: AnimationTrack, fadeTime: number?, weight: number?, speed: number?)
	if self.Destroyed then
		return
	end

	local fade = fadeTime or 0.100000001
	local targetWeight = weight or self.Weight or 1

	self.Weight = targetWeight
	self.WeightTarget = targetWeight
	self.Speed = speed or 1

	self._fadeStart = self.WeightCurrent
	self._fadeElapsed = 0
	self._fadeTarget = targetWeight
	self._fadeDuration = fade
	self._stopping = false

	if fade <= 0 then
		self.WeightCurrent = targetWeight
	end

	if not self.IsPlaying then
		self.IsPlaying = true
		self.TimePosition = 0

		if #self._markers > 0 or #self._keyframeEvents > 0 then
			self:_fireEvents(-1, 0)
		end

		self.Animator.AnimationPlayed:Fire(self)
	end
end

AnimationTrack.Stop = function(self: AnimationTrack, fadeTime: number?)
	local fade = fadeTime or 0.100000001

	if not self.IsPlaying then
		return
	end

	if fade <= 0 then
		self.WeightCurrent = 0
		self._fadeTarget = 0
		self._fadeDuration = 0
		self._stopping = false
		self.IsPlaying = false
		self.TimePosition = 0
		self.Stopped:Fire()
		self.Ended:Fire()
		return
	end

	self._fadeStart = self.WeightCurrent
	self._fadeElapsed = 0
	self._fadeTarget = 0
	self._fadeDuration = fade
	self._stopping = true
end

AnimationTrack.GetTimePosition = function(self: AnimationTrack): number
	return self.TimePosition
end

AnimationTrack.SetTimePosition = function(self: AnimationTrack, t: number)
	self.TimePosition = math_clamp(t, 0, self.Length)
end

AnimationTrack.Destroy = function(self: AnimationTrack)
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self:Stop(0)

	self.Ended:Destroy()
	self.Stopped:Destroy()
	self.DidLoop:Destroy()
	self.KeyframeReached:Destroy()
	for _, signal in self._markerReachedSignals do
		signal:Destroy()
	end

	local fields: any = self
	fields._keyframes = nil
	fields._jointList = nil
	fields._rootTimeline = nil
	fields._markers = nil
	fields._keyframeEvents = nil
	fields._keyframeTimes = nil
	fields._markerReachedSignals = nil
end

function AnimationTrack.new(animator: Animator, data: AnimationData): AnimationTrack
	assert(animator, "AnimationTrack: Animator is required")
	assert(data and data.Keyframes, "AnimationTrack: Invalid animation data")

	local self: any = setmetatable({}, AnimationTrack)

	self.Animator = animator
	self.Name = data.Name or "AnimationTrack"
	self._keyframes = data.Keyframes
	local keyframes: {KeyframeData} = data.Keyframes
	self.Length = data.Length or (keyframes[#keyframes] and keyframes[#keyframes].Time) or 0

	self.IsPlaying = false
	self.Destroyed = false
	self.Looped = data.Loop or false
	self.Speed = 1
	self.TimePosition = 0

	self.Weight = 1
	self.WeightTarget = 1
	self.WeightCurrent = 0
	self.FadeTime = 0.1

	self.Priority = data.Priority or 0
	self._sortPriority = 0

	self._fadeStart = 0
	self._fadeElapsed = 0
	self._fadeTarget = 0
	self._fadeDuration = 0
	self._stopping = false

	local jointByKey: {[string]: JointTimeline} = {}
	local jointList: {JointTimeline} = {}
	local rootTimeline: {TimelineEntry}? = nil
	local rootName: string? = nil
	local markers: {MarkerEntry} = {}
	local keyframeEvents: {KeyframeEntry} = {}
	local keyframeTimes: {[string]: number} = {}

	for _, kf in keyframes do
		local time = kf.Time

		local keyframeName = kf.Name
		if keyframeName then
			if keyframeTimes[keyframeName] == nil then
				keyframeTimes[keyframeName] = time
			end
			if keyframeName ~= "Keyframe" then
				table_insert(keyframeEvents, {Time = time, Name = keyframeName})
			end
		end

		if kf.Markers then
			for _, marker in kf.Markers do
				table_insert(markers, {Time = time, Name = marker.Name, Value = marker.Value})
			end
		end

		if not kf.Poses then
			continue
		end

		for _, pose in kf.Poses do
			local styleName, directionName = pose[4] or "Linear", pose[5] or "In"
			local styleTable = TweenFunctions[styleName]
			if not styleTable then
				warn(`AnimationTrack: unknown easing style "{styleName}", using Linear`)
				styleTable = TweenFunctions.Linear
			end

			local entry: TimelineEntry = {
				Time = time,
				CFrame = pose[3],
				Ease = (styleTable :: any)[directionName] or Linear
			}

			local part0Name: string? = pose[1]
			local part1Name: string = pose[2]
			if part0Name == nil then
				if rootName == nil then
					rootName = part1Name
					rootTimeline = {}
				end
				if part1Name == rootName and rootTimeline then
					table_insert(rootTimeline, entry)
				end
			else
				local key = JointKey(part0Name, part1Name)
				local joint = jointByKey[key]
				if not joint then
					joint = {
						Name = part1Name,
						Part0 = part0Name,
						Key = key,
						Timeline = {},
						Index = nil,
						Version = -1,
						MotorKey = nil
					}
					jointByKey[key] = joint
					table_insert(jointList, joint)
				end
				table_insert(joint.Timeline, entry)
			end
		end
	end

	for _, joint in jointList do
		ensureSorted(joint.Timeline)
	end
	if rootTimeline then
		ensureSorted(rootTimeline)
	end
	table_sort(markers, SortByTime)
	table_sort(keyframeEvents, SortByTime)

	self._jointList = jointList
	self._rootTimeline = rootTimeline
	self._rootIndex = nil
	self._markers = markers
	self._keyframeEvents = keyframeEvents
	self._keyframeTimes = keyframeTimes

	self.Stopped = CreateSignal()
	self.Ended = CreateSignal()
	self.DidLoop = CreateSignal()
	self.KeyframeReached = CreateSignal()
	self._markerReachedSignals = {}

	return self :: AnimationTrack
end

--// Animator //
local Animator: any = {}
Animator.__index = Animator

local Animators: {[Instance]: Animator} = setmetatable({}, {__mode = "k"}) :: any
local AnimationDataCache: {[string]: AnimationData} = {}

local Register = function(Name: string, Sequence: any, CurveSampleRate: number?): AnimationData?
	assert(type(Name) == "string", "Unable to register Sequence with non-string type")

	local Cache = AnimationDataCache[Name]
	if Cache then
		return Cache
	end

	local Data: AnimationData
	if typeof(Sequence) == "Instance" then
		Data = Extract(Name, Sequence, false, CurveSampleRate)
	else
		local Deserialized = Deserialize(Sequence)
		if type(Deserialized) ~= "table" or type(Deserialized.Keyframes) ~= "table" then
			return warn("Failed to Import: serialized data is not valid animation data.") :: any
		end
		Data = Deserialized
		Data.Name = Name
	end

	AnimationDataCache[Name] = Data
	return Data
end

local GetAnimationDataWithName = function(name: string): AnimationData?
	return AnimationDataCache[name]
end

local trackPartName = function(part: Instance, onRenamed: (string) -> ()): RBXScriptConnection
	return part:GetPropertyChangedSignal("Name"):Connect(function()
		onRenamed(part.Name)
	end)
end

local GetJointParts = function(joint: any): (Instance?, Instance?)
	if joint:IsA("Motor6D") then
		return joint.Part0, joint.Part1
	elseif joint:IsA("AnimationConstraint") then
		local attachment0, attachment1 = joint.Attachment0, joint.Attachment1
		return attachment0 and attachment0.Parent, attachment1 and attachment1.Parent
	end
	return nil, nil
end

local trackJoint = function(
	joint: any,
	onSet: (part0Name: string?, part1Name: string, joint: any) -> (),
	onUnset: (part0Name: string?, part1Name: string) -> ()
): () -> ()
	local currentPart0Name: string?, currentPart1Name: string?
	local nameConnections: {RBXScriptConnection} = {}

	local clearNameConnections = function()
		for _, connection in nameConnections do
			connection:Disconnect()
		end
		table_clear(nameConnections)
	end

	local unbind = function()
		if currentPart1Name then
			onUnset(currentPart0Name, currentPart1Name)
			currentPart0Name, currentPart1Name = nil, nil
		end
		clearNameConnections()
	end

	local bind = function(part0: Instance?, part1: Instance?)
		if not part1 then
			return
		end

		currentPart0Name = part0 and part0.Name or nil
		currentPart1Name = part1.Name
		onSet(currentPart0Name, part1.Name, joint)

		table_insert(nameConnections, trackPartName(part1, function(newName)
			onUnset(currentPart0Name, currentPart1Name :: string)
			currentPart1Name = newName
			onSet(currentPart0Name, newName, joint)
		end))

		if part0 then
			table_insert(nameConnections, trackPartName(part0, function(newName)
				onUnset(currentPart0Name, currentPart1Name :: string)
				currentPart0Name = newName
				onSet(newName, currentPart1Name :: string, joint)
			end))
		end
	end

	local rebind = function()
		unbind()
		local part0, part1 = GetJointParts(joint)
		bind(part0, part1)
	end

	rebind()

	local structureConnections: {RBXScriptConnection} = {}
	if joint:IsA("Motor6D") then
		table_insert(structureConnections, joint:GetPropertyChangedSignal("Part0"):Connect(rebind))
		table_insert(structureConnections, joint:GetPropertyChangedSignal("Part1"):Connect(rebind))
	elseif joint:IsA("AnimationConstraint") then
		table_insert(structureConnections, joint:GetPropertyChangedSignal("Attachment0"):Connect(rebind))
		table_insert(structureConnections, joint:GetPropertyChangedSignal("Attachment1"):Connect(rebind))
	end

	return function()
		for _, connection in structureConnections do
			connection:Disconnect()
		end
		unbind()
	end
end

local UsesTransform = function(joint: any): boolean
	if typeof(joint) == "Instance" then
		return joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")
	end
	return joint.Transform ~= nil
end

local registerMotor = function(self: Animator, part0Name: string?, part1Name: string, joint: any)
	local key = JointKey(part0Name, part1Name)
	self._motors[key] = joint
	self._motorPart1[key] = part1Name

	local usesTransform = UsesTransform(joint)
	self._motorUsesTransform[key] = usesTransform
	if not usesTransform then
		local ok, restC0 = pcall(function()
			return joint.C0
		end)
		self._motorRestC0[key] = (ok and restC0) or CFrame_identity
	end

	self._motorVersion += 1
	table_clear(self._fallbackCache)
end

local unregisterMotor = function(self: Animator, part0Name: string?, part1Name: string, joint: any)
	local key = JointKey(part0Name, part1Name)
	if self._motors[key] == joint then
		self._motors[key] = nil
		self._motorPart1[key] = nil
		self._motorUsesTransform[key] = nil
		self._motorRestC0[key] = nil

		self._motorVersion += 1
		table_clear(self._fallbackCache)
	end
end

local resolveMotor = function(self: Animator, joint: JointTimeline): string?
	local version = self._motorVersion
	if joint.Version ~= version then
		joint.Version = version

		local key: string? = joint.Key
		if self._motors[joint.Key] == nil then
			local cache = self._fallbackCache
			local cached = cache[joint.Name]
			if cached == nil then
				cached = false
				local found: string? = nil
				local count = 0
				for motorKey, part1Name in self._motorPart1 do
					if part1Name == joint.Name then
						count += 1
						found = motorKey
					end
				end
				if count == 1 and found then
					cached = found
				end
				cache[joint.Name] = cached
			end
			key = if cached then cached :: string else nil
		end
		joint.MotorKey = key
	end
	return joint.MotorKey
end

local applyPose = function(self: Animator, jointResult: {[string]: CFrame}, rootResult: CFrame?)
	local usesTransform = self._motorUsesTransform
	local restC0 = self._motorRestC0

	for key, motor in self._motors do
		local pose = jointResult[key] or CFrame_identity

		if usesTransform[key] then
			motor.Transform = pose
		else
			motor.C0 = restC0[key] * pose
		end
	end

	if self._options.ApplyRootMotion and self.RootPart then
		self.RootPart.CFrame = rootResult or self.RootBaseCFrame
	end
end

Animator._step = function(self: Animator, dt: number)
	self.Stepped:Fire(dt)

	local tracks = self._tracks
	local active = self._activeScratch
	table_clear(active)
	local activeCount = 0
	local anyPlaying = false

	local i = 1
	while i <= #tracks do
		local track = tracks[i]
		if track.Destroyed then
			table_remove(tracks, i)
			continue
		end

		i += 1
		if track.IsPlaying then
			anyPlaying = true
			track:_step(dt)

			if not track.Destroyed and track.IsPlaying and track.WeightCurrent > 0 then
				local priority = GetPriorityValue(track.Priority)
				track._sortPriority = priority

				activeCount += 1
				local j = activeCount
				while j > 1 and active[j - 1]._sortPriority > priority do
					active[j] = active[j - 1]
					j -= 1
				end
				active[j] = track
			end
		end
	end

	local jointResult = self._jointResultScratch
	local groupPriority = self._groupPriorityScratch
	local groupCFrame = self._groupCFrameScratch
	local groupWeight = self._groupWeightScratch
	table_clear(jointResult)
	table_clear(groupPriority)
	table_clear(groupCFrame)
	table_clear(groupWeight)

	if not anyPlaying then
		if self._applied then
			self._applied = false
			applyPose(self, jointResult, nil)
		end
		return
	end
	self._applied = true

	local rootBase = self.RootBaseCFrame
	local rootResult: CFrame? = nil
	local rootPriority: number? = nil
	local rootGroupCFrame: CFrame = rootBase
	local rootGroupWeight = 0

	for k = 1, activeCount do
		local track = active[k]

		if track.Destroyed or not track.IsPlaying then
			continue
		end

		local weight = track.WeightCurrent
		if weight <= 0 then
			continue
		end

		local priority = track._sortPriority
		local t = track.TimePosition

		for _, joint in track._jointList do
			local motorKey = resolveMotor(self, joint)
			if motorKey == nil then
				continue
			end

			local cframe, index = sampleTimeline(joint.Timeline, joint.Index, t)
			joint.Index = index

			local currentPriority = groupPriority[motorKey]
			if currentPriority == nil then
				groupPriority[motorKey] = priority
				groupCFrame[motorKey] = cframe
				groupWeight[motorKey] = weight
			elseif currentPriority == priority then
				local sum = groupWeight[motorKey] + weight
				groupWeight[motorKey] = sum
				groupCFrame[motorKey] = Lerp(groupCFrame[motorKey], cframe, weight / sum)
			else
				local previousWeight = groupWeight[motorKey]
				if previousWeight >= 1 then
					jointResult[motorKey] = groupCFrame[motorKey]
				else
					jointResult[motorKey] = Lerp(jointResult[motorKey] or CFrame_identity, groupCFrame[motorKey], previousWeight)
				end
				groupPriority[motorKey] = priority
				groupCFrame[motorKey] = cframe
				groupWeight[motorKey] = weight
			end
		end

		local rootTimeline = track._rootTimeline
		if rootTimeline then
			local rootPose, rootIndex = sampleTimeline(rootTimeline, track._rootIndex, t)
			track._rootIndex = rootIndex
			rootPose = rootBase * rootPose

			if rootPriority == nil then
				rootPriority, rootGroupCFrame, rootGroupWeight = priority, rootPose, weight
			elseif rootPriority == priority then
				rootGroupWeight += weight
				rootGroupCFrame = Lerp(rootGroupCFrame, rootPose, weight / rootGroupWeight)
			else
				if rootGroupWeight >= 1 then
					rootResult = rootGroupCFrame
				else
					rootResult = Lerp(rootResult or rootBase, rootGroupCFrame, rootGroupWeight)
				end
				rootPriority, rootGroupCFrame, rootGroupWeight = priority, rootPose, weight
			end
		end
	end

	for key in groupPriority do
		local totalWeight = groupWeight[key]
		if totalWeight >= 1 then
			jointResult[key] = groupCFrame[key]
		else
			jointResult[key] = Lerp(jointResult[key] or CFrame_identity, groupCFrame[key], totalWeight)
		end
	end
	if rootPriority ~= nil then
		if rootGroupWeight >= 1 then
			rootResult = rootGroupCFrame
		else
			rootResult = Lerp(rootResult or rootBase, rootGroupCFrame, rootGroupWeight)
		end
	end

	applyPose(self, jointResult, rootResult)
end

Animator.ResetRootBase = function(self: Animator)
	self.RootBaseCFrame = if self.RootPart then self.RootPart.CFrame else CFrame_identity
end

Animator.LoadAnimation = function(self: Animator, animationDataOrName: AnimationData | string): AnimationTrack
	local data: AnimationData
	if type(animationDataOrName) == "string" then
		local found = GetAnimationDataWithName(animationDataOrName)
		assert(found, `Animator:LoadAnimation: no animation registered under the name "{animationDataOrName}"`)
		data = found
	else
		data = animationDataOrName :: AnimationData
	end

	local track = AnimationTrack.new(self, data)
	table_insert(self._tracks, track)
	return track
end

Animator.GetTracks = function(self: Animator): {AnimationTrack}
	local tracks: {AnimationTrack} = {}
	for _, track in self._tracks do
		if not track.Destroyed then
			table_insert(tracks, track)
		end
	end
	return tracks
end

Animator.GetPlayingAnimationTracks = function(self: Animator): {AnimationTrack}
	local tracks: {AnimationTrack} = {}
	for _, track in self._tracks do
		if track.IsPlaying and not track.Destroyed then
			table_insert(tracks, track)
		end
	end
	return tracks
end

Animator.StopAllTracks = function(self: Animator, fadeTime: number?)
	for _, track in self:GetPlayingAnimationTracks() do
		track:Stop(fadeTime)
	end
end

Animator.new = function(config: AnimatorConfig | Instance): Animator
	local options: AnimatorConfig
	if typeof(config) == "Instance" then
		options = {Rig = config :: Instance}
	else
		options = (config or {}) :: AnimatorConfig
	end
	local rig = options.Rig
	local joints = options.Joints

	local isRealRig = rig ~= nil and typeof(rig) == "Instance"
	assert(rig ~= nil or joints ~= nil, "Animator.new: config.Rig or config.Joints is required")

	if isRealRig then
		local existing = Animators[rig :: Instance]
		if existing then
			return existing
		end
	end

	local self: Animator = setmetatable({}, Animator) :: any
	local fields: any = self

	fields.Rig = rig
	fields.RootPart = options.RootPart or (isRealRig and ((rig :: any).PrimaryPart or (rig :: Instance):FindFirstChild("HumanoidRootPart"))) or nil

	self.RootBaseCFrame = if self.RootPart then self.RootPart.CFrame else CFrame_identity

	self._options = options
	self._destroyed = false
	self._applied = false
	self._tracks = {}
	self._motors = {}
	self._motorPart1 = {}
	self._motorUsesTransform = {}
	self._motorRestC0 = {}
	self._motorVersion = 0
	self._fallbackCache = {}
	self._joints = {}
	self._jointTrackers = {}
	self._connections = {}
	self._collection = nil

	self._activeScratch = {}
	self._jointResultScratch = {}
	self._groupPriorityScratch = {}
	self._groupCFrameScratch = {}
	self._groupWeightScratch = {}

	self.Stepped = CreateSignal()
	self.AnimationPlayed = CreateSignal()

	local onJointAdded = function(joint: Instance)
		if self._jointTrackers[joint] then
			return
		end
		self._joints[joint] = true
		self._jointTrackers[joint] = trackJoint(joint, function(part0Name, part1Name, j)
			registerMotor(self, part0Name, part1Name, j)
		end, function(part0Name, part1Name)
			unregisterMotor(self, part0Name, part1Name, joint)
		end)
	end

	local onJointRemoving = function(joint: Instance)
		local stopTracker = self._jointTrackers[joint]
		if stopTracker then
			stopTracker()
			self._jointTrackers[joint] = nil
		end
		self._joints[joint] = nil
	end

	if isRealRig then
		local collection = (CollectionService :: any):CreateCollection("Motor6D, AnimationConstraint", rig)
		collection.OnAdded = onJointAdded
		collection.OnRemoved = onJointRemoving
		self._collection = collection

		table_insert(self._connections, (rig :: Instance).Destroying:Connect(function()
			if not self._destroyed then
				self:Destroy()
			end
		end))
	end

	if joints then
		for key, jointObject in joints do
			local part1Name = key[2]
			if part1Name then
				registerMotor(self, key[1], part1Name, jointObject)
			end
		end
	end

	self._lastClock = osclock()
	self._preanimationConnection = PreAnimation:Connect(function()
		local now = osclock()
		local dt = now - self._lastClock
		self._lastClock = now
		self:_step(dt)
	end)

	if isRealRig then
		Animators[rig :: Instance] = self
	end

	return self
end

Animator.Destroy = function(self: Animator)
	assert(self, "Animator not found")
	assert(not self._destroyed, "Cannot destroy already destroyed Animator")
	self._destroyed = true

	if self._preanimationConnection then
		self._preanimationConnection:Disconnect()
		self._preanimationConnection = nil
	end
	for _, connection in self._connections do
		connection:Disconnect()
	end
	if self._collection then
		self._collection:Destroy()
		self._collection = nil
	end
	for _, stopTracker in self._jointTrackers do
		stopTracker()
	end
	for _, track in self._tracks do
		track:Destroy()
	end

	self.Stepped:Destroy()
	self.AnimationPlayed:Destroy()

	local rig = self.Rig
	if rig ~= nil and Animators[rig] == self then
		Animators[rig] = nil
	end

	table_clear(self._tracks)
	table_clear(self._joints)
	table_clear(self._jointTrackers)
	table_clear(self._connections)
	table_clear(self._motors)
	table_clear(self._motorPart1)
	table_clear(self._motorUsesTransform)
	table_clear(self._motorRestC0)

	table_clear(self :: any)
	setmetatable(self :: any, nil)
end

return {
	new = Animator.new :: (config: AnimatorConfig | Instance) -> Animator,
	Register = Register,
	NewEasing = NewEasing,

	Serialize = Serialize,
	Deserialize = Deserialize,

	SerializeToString = function(value: any): string
		return buffer_tostring(Serialize(value))
	end,

	SerializeSequence = function(name: string, sequence: Instance, curveSampleRate: number?): buffer
		return Serialize(Extract(name, sequence, false, curveSampleRate))
	end,
}
