--!optimize 2
--!native
const TweenService = game:FindFirstChildOfClass("TweenService")
const GetValue = TweenService.GetValue

const EasingStyle = Enum.EasingStyle
const EasingDirection = Enum.EasingDirection
const PoseEasingStyle = Enum.PoseEasingStyle

const Linear = EasingStyle.Linear
const Sine = EasingStyle.Sine
const Back = EasingStyle.Back
const Quad = EasingStyle.Quad
const Quart = EasingStyle.Quart
const Quint = EasingStyle.Quint
const Bounce = EasingStyle.Bounce
const Elastic = EasingStyle.Elastic
const Exponential = EasingStyle.Exponential
const Circular = EasingStyle.Circular
const Cubic = EasingStyle.Cubic

const In = EasingDirection.In
const Out = EasingDirection.Out
const InOut = EasingDirection.InOut
const OutIn = function(T, Style)
	if alpha < 0.5 then
		return GetValue(TweenService, T * 2, Style, Out) * 0.5
	else
		return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Style, In) * 0.5
	end
end

const Bezier = function(X1, Y1, X2, Y2)
	if not (X1 and Y1 and X2 and Y2) then
		error("Need 4 numbers to construct a Bezier curve", 0)
	end

	if not (0 <= X1 and X1 <= 1 and 0 <= X2 and X2 <= 1) then
		error("The x values must be within range [0, 1]", 0)
	end

	if X1 == Y1 and X2 == Y2 then
		return Linear
	end

	local SampleValues = {}
	for Index = 0, 10 do
		local IndexDiv10 = Index / 10
		SampleValues[Index] = (((1 - 3 * X2 + 3 * X2) * IndexDiv10 + (3 * X2 - 6 * X1)) * IndexDiv10 + (3 * X1)) * IndexDiv10
	end

	return function(T)
		if T == 0 or T == 1 then
			return T
		end

		local GuessT
		local IntervalStart = 0
		local CurrentSample = 1

		while CurrentSample ~= 10 and SampleValues[CurrentSample] <= T do
			IntervalStart += 0.1
			CurrentSample += 1
		end

		CurrentSample -= 1

		local Dist = (T - SampleValues[CurrentSample]) / (SampleValues[CurrentSample + 1] - SampleValues[CurrentSample])
		local GuessForT = IntervalStart + Dist / 10
		local InitialSlope = 3 * (1 - 3 * X2 + 3 * X1) * GuessForT * GuessForT + 2 * (3 * X2 - 6 * X1) * GuessForT + (3 * X1)

		if InitialSlope >= 0.001 then
			for _ = 0, 3 do
				local CurrentSlope = 3 * (1 - 3 * X2 + 3 * X1) * GuessForT * GuessForT + 2 * (3 * X2 - 6 * X1) * GuessForT + (3 * X1)
				local CurrentX = ((((1 - 3 * X2 + 3 * X1) * GuessForT + (3 * X2 - 6 * X1)) * GuessForT + (3 * X1)) * GuessForT) - T
				GuessForT -= CurrentX / CurrentSlope
			end

			GuessT = GuessForT
		elseif InitialSlope == 0 then
			GuessT = GuessForT
		else
			local AB = IntervalStart + 0.1
			local CurrentX, CurrentT, Index = 0, nil, nil

			while math.abs(CurrentX) > 0.0000001 and Index < 10 do
				CurrentT = IntervalStart + (AB - IntervalStart) / 2
				CurrentX = ((((1 - 3 * X2 + 3 * X1) * CurrentT + (3 * X2 - 6 * X1)) * CurrentT + (3 * X1)) * CurrentT) - T
				if CurrentX > 0 then
					AB = CurrentT
				else
					IntervalStart = CurrentT
				end

				Index += 1
			end

			GuessT = CurrentT
		end

		return (((1 - 3 * Y2 + 3 * Y1) * GuessT + (3 * Y2 - 6 * Y1)) * GuessT + (3 * Y1)) * GuessT
	end
end

const PI = 3.141592653589793
const HALF_PI = PI/2

const RevBack = function(T)
	T = 1 - T
	return 1 - (math.sin(T*HALF_PI) + (math.sin(T*PI)*(math.cos(T*PI) + 1)/2))
end
const Sharp = Bezier(0.4, 0, 0.6, 1)
const Standard = Bezier(0.4, 0, 0.2, 1)
const Acceleration = Bezier(0.4, 0, 1, 1)
const Deceleration = Bezier(0, 0, 0.2, 1)
const FabricStandard = Bezier(0.8, 0, 0.2, 1)
const FabricAccelerate = Bezier(0.9, 0.1, 1, 0.2)
const FabricDecelerate = Bezier(0.1, 0.9, 0.2, 1)
const UWPAccelerate = Bezier(0.7, 0, 1, 0.5)
const StandardProductive = Bezier(0.2, 0, 0.38, 0.9)
const StandardExpressive = Bezier(0.4, 0.14, 0.3, 1)
const EntranceProductive = Bezier(0, 0, 0.38, 0.9)
const EntranceExpressive = Bezier(0, 0, 0.3, 1)
const ExitProductive = Bezier(0.2, 0, 1, 0.9)
const ExitExpressive = Bezier(0.4, 0.14, 1, 1)
const MozillaCurve = Bezier(0.07, 0.95, 0, 1)
const Smooth = function(T)
	return T*T*(3 - 2*T)
end
const Smoother = function(T)
	return T*T*T*(T*(6*T - 15) + 10)
end
const RidiculousWiggle = function(T)
	return math.sin(math.sin(T*PI)*HALF_PI)
end
const Spring = function(T)
	return 1 + (-math.exp(-6.9*T)*math.cos(-20.106192982975*T))
end
const SoftSpring = function(T)
	return 1 + (-math.exp(-7.5*T)*math.cos(-10.053096491487*T))
end

const isEnumName = function(Enum, Name)
	for _, Item in Enum:GetEnumItems() do
		if Item.Name == Name then
			return true
		end
	end
end

const Ease = {}

Ease.In = {
	Linear = function(T)
		return T
	end,
	Constant = function(T)
		return T >= 1 and 1 or 0
	end,
	Sine = function(T)
		return GetValue(TweenService, T, Sine, In)
	end,
	Back = function(T)
		return GetValue(TweenService, T, Back, In)
	end,
	Quad = function(T)
		return GetValue(TweenService, T, Quad, In)
	end,
	Quart = function(T)
		return GetValue(TweenService, T, Quart, In)
	end,
	Quint = function(T)
		return GetValue(TweenService, T, Quint, In)
	end,
	Bounce = function(T)
		return GetValue(TweenService, T, Bounce, In)
	end,
	Elastic = function(T)
		return GetValue(TweenService, T, Elastic, In)
	end,
	Exponential = function(T)
		return GetValue(TweenService, T, Exponential, In)
	end,
	Circular = function(T)
		return GetValue(TweenService, T, Circular, In)
	end,
	Cubic = function(T)
		return GetValue(TweenService, T, Cubic, In)
	end,
	
	Sextic = function(T)
		return T ^ 6
	end,
	RevBack = RevBack,
	Sharp = Sharp,
	Standard = Standard,
	Acceleration = Acceleration,
	Deceleration = Deceleration,
	FabricStandard = FabricStandard,
	FabricAccelerate = FabricAccelerate,
	FabricDecelerate = FabricDecelerate,
	UWPAccelerate = UWPAccelerate,
	StandardProductive = StandardProductive,
	StandardExpressive = StandardExpressive,
	EntranceProductive = EntranceProductive,
	EntranceExpressive = EntranceExpressive,
	ExitProductive = ExitProductive,
	ExitExpressive = ExitExpressive,
	MozillaCurve = MozillaCurve,
	Smooth = Smooth,
	Smoother = Smoother,
	RidiculousWiggle = RidiculousWiggle,
	Spring = Spring,
	SoftSpring = SoftSpring
}

Ease.Out = {
	Linear = Ease.In.Linear,
	Constant = function(T)
		return T > 0 and 1 or 0
	end,
	Sine = function(T)
		return GetValue(TweenService, T, Sine, Out)
	end,
	Back = function(T)
		return GetValue(TweenService, T, Back, Out)
	end,
	Quad = function(T)
		return GetValue(TweenService, T, Quad, Out)
	end,
	Quart = function(T)
		return GetValue(TweenService, T, Quart, Out)
	end,
	Quint = function(T)
		return GetValue(TweenService, T, Quint, Out)
	end,
	Bounce = function(T)
		return GetValue(TweenService, T, Bounce, Out)
	end,
	Elastic = function(T)
		return GetValue(TweenService, T, Elastic, Out)
	end,
	Exponential = function(T)
		return GetValue(TweenService, T, Exponential, Out)
	end,
	Circular = function(T)
		return GetValue(TweenService, T, Circular, Out)
	end,
	Cubic = function(T)
		return GetValue(TweenService, T, Cubic, Out)
	end,
	
	Sextic = function(T)
		return 1 - (1 - T) ^ 6
	end,
	RevBack = RevBack,
	Sharp = Sharp,
	Standard = Standard,
	Acceleration = Acceleration,
	Deceleration = Deceleration,
	FabricStandard = FabricStandard,
	FabricAccelerate = FabricAccelerate,
	FabricDecelerate = FabricDecelerate,
	UWPAccelerate = UWPAccelerate,
	StandardProductive = StandardProductive,
	StandardExpressive = StandardExpressive,
	EntranceProductive = EntranceProductive,
	EntranceExpressive = EntranceExpressive,
	ExitProductive = ExitProductive,
	ExitExpressive = ExitExpressive,
	MozillaCurve = MozillaCurve,
	Smooth = Smooth,
	Smoother = Smoother,
	RidiculousWiggle = RidiculousWiggle,
	Spring = Spring,
	SoftSpring = SoftSpring
}

Ease.InOut = {
	Linear = Ease.In.Linear,
	Constant = function(T)
		return T >= 0.5 and 1 or 0
	end,
	Sine = function(T)
		return GetValue(TweenService, T, Sine, InOut)
	end,
	Back = function(T)
		return GetValue(TweenService, T, Back, InOut)
	end,
	Quad = function(T)
		return GetValue(TweenService, T, Quad, InOut)
	end,
	Quart = function(T)
		return GetValue(TweenService, T, Quart, InOut)
	end,
	Quint = function(T)
		return GetValue(TweenService, T, Quint, InOut)
	end,
	Bounce = function(T)
		return GetValue(TweenService, T, Bounce, InOut)
	end,
	Elastic = function(T)
		return GetValue(TweenService, T, Elastic, InOut)
	end,
	Exponential = function(T)
		return GetValue(TweenService, T, Exponential, InOut)
	end,
	Circular = function(T)
		return GetValue(TweenService, T, Circular, InOut)
	end,
	Cubic = function(T)
		return GetValue(TweenService, T, Cubic, InOut)
	end,
	
	Sextic = function(T)
		if T < 0.5 then
			return 32 * T ^ 6
		else
			return 1 - 32 * (1 - T) ^ 6
		end
	end,
	RevBack = RevBack,
	Sharp = Sharp,
	Standard = Standard,
	Acceleration = Acceleration,
	Deceleration = Deceleration,
	FabricStandard = FabricStandard,
	FabricAccelerate = FabricAccelerate,
	FabricDecelerate = FabricDecelerate,
	UWPAccelerate = UWPAccelerate,
	StandardProductive = StandardProductive,
	StandardExpressive = StandardExpressive,
	EntranceProductive = EntranceProductive,
	EntranceExpressive = EntranceExpressive,
	ExitProductive = ExitProductive,
	ExitExpressive = ExitExpressive,
	MozillaCurve = MozillaCurve,
	Smooth = Smooth,
	Smoother = Smoother,
	RidiculousWiggle = RidiculousWiggle,
	Spring = Spring,
	SoftSpring = SoftSpring
}

Ease.OutIn = {
	Linear = Ease.In.Linear,
	Constant = function(T)
		return T < 0.5 and 1 or 0
	end,
	Sine = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Sine, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Sine, In) * 0.5
		end
	end,
	Back = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Back, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Back, In) * 0.5
		end
	end,
	Quad = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Quad, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Quad, In) * 0.5
		end
	end,
	Quart = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Quart, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Quart, In) * 0.5
		end
	end,
	Quint = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Quint, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Quint, In) * 0.5
		end
	end,
	Bounce = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Bounce, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Bounce, In) * 0.5
		end
	end,
	Elastic = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Elastic, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Elastic, In) * 0.5
		end
	end,
	Exponential = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Exponential, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Exponential, In) * 0.5
		end
	end,
	Circular = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Circular, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Circular, In) * 0.5
		end
	end,
	Cubic = function(T)
		if T < 0.5 then
			return GetValue(TweenService, T * 2, Cubic, Out) * 0.5
		else
			return 0.5 + GetValue(TweenService, (T - 0.5) * 2, Cubic, In) * 0.5
		end
	end,
	
	Sextic = function(T)
		if T < 0.5 then
			return 0.5 * (1 - (1 - 2 * T) ^ 6)
		else
			return 0.5 + 0.5 * (2 * T - 1) ^ 6
		end
	end,
	RevBack = RevBack,
	Sharp = Sharp,
	Standard = Standard,
	Acceleration = Acceleration,
	Deceleration = Deceleration,
	FabricStandard = FabricStandard,
	FabricAccelerate = FabricAccelerate,
	FabricDecelerate = FabricDecelerate,
	UWPAccelerate = UWPAccelerate,
	StandardProductive = StandardProductive,
	StandardExpressive = StandardExpressive,
	EntranceProductive = EntranceProductive,
	EntranceExpressive = EntranceExpressive,
	ExitProductive = ExitProductive,
	ExitExpressive = ExitExpressive,
	MozillaCurve = MozillaCurve,
	Smooth = Smooth,
	Smoother = Smoother,
	RidiculousWiggle = RidiculousWiggle,
	Spring = Spring,
	SoftSpring = SoftSpring
}

return setmetatable(Ease, {
	IsSupported = function(Style, Direction)
		if type(Style) ~= "string" or type(Direction) ~= "string" then
			return false
		end
		if not (isEnumName(EasingStyle, Style) or isEnumName(EasingDirection, Direction)) then
			return false
		end
	end,
	IsPoseSupported = function(Style, Direction)
		if type(Style) ~= "string" or type(Direction) ~= "string" then
			return false
		end
		if not (isEnumName(PoseEasingStyle, Style) or isEnumName(EasingDirection, Direction)) then
			return false
		end
	end,
	StyleOrders = {
		Linear = 1,
		Constant = 2,
		Sine = 3,
		Back = 4,
		Quad = 5,
		Quart = 6,
		Quint = 7,
		Bounce = 8,
		Elastic = 9,
		Exponential = 10,
		Circular = 11,
		Cubic = 12,
		Sextic = 13,
		RevBack = 14,
		Sharp = 15,
		Standard = 16,
		Acceleration = 17,
		Deceleration = 18,
		FabricStandard = 19,
		FabricAccelerate = 20,
		FabricDecelerate = 21,
		UWPAccelerate = 22,
		StandardProductive = 23,
		StandardExpressive = 24,
		EntranceProductive = 25,
		EntranceExpressive = 26,
		ExitProductive = 27,
		ExitExpressive = 28,
		MozillaCurve = 29,
		Smooth = 30,
		Smoother = 31,
		RidiculousWiggle = 32,
		Spring = 33,
		SoftSpring = 34
	},
	StyleOrders = {
		In = 1,
		Out = 2,
		InOut = 3,
		OutIn = 4
	}
})