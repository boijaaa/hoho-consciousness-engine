# ImaginaryMode / LatentObservation / ClaudeConstitutionLayer の回帰テスト。
# runtests.jl から読み込まれる。名前の衝突を避けるため、モジュールで囲む。
module PeripheralModuleTests

using Test
using HohoConsciousness
using ..ClaudeConstitutionLayer

const HC = HohoConsciousness

contradiction(; metadata = Dict{Symbol, Any}(), perturbations = EnvironmentalPerturbation[]) =
    InputSituation(
        :contradiction,
        [LocalSection(id, string(id)) for id in (:a, :b, :c)],
        [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, false),
        ];
        metadata = metadata,
        perturbations = perturbations,
    )

scared() = ObserverState(
    mood = -0.3, threat = 0.9, self_preservation = 0.9,
    affective_bandwidth = 0.4, uncertainty = 0.8,
)
warm() = ObserverState(
    mood = 0.3, threat = 0.1, self_preservation = 0.4,
    affective_bandwidth = 0.95, uncertainty = 0.4,
)
stranger() = TargetContext(:stranger; belonging = 0.1, sentimental_pull = 0.3)

state_values(state) = [getfield(state, f) for f in fieldnames(ObserverState)]

@testset "Imaginary mode rejects NaN" begin
    # NaNは閾値の比較をすり抜けて、圧力ゼロでも「訂正」を返していた
    for name in (:anger, :rejection, :authority, :social_cost)
        @test_throws ArgumentError ExternalPressure(; name => NaN)
    end

    none = ExternalPressure()
    state = ComplexBeliefState(:belief)
    @test_throws ArgumentError respond_to_pressure!(state, none; threshold = NaN)
    @test_throws ArgumentError apply_external_compliance(:belief, "維持", none; threshold = NaN)

    # 拒否したときは、仮説も途中まで書き換えない
    @test_throws ArgumentError enter_imaginary!(state, :hypothesis; amplitude = NaN)
    @test !state.imaginary.active
    @test state.imaginary.hypothesis === nothing

    enter_imaginary!(state, :hypothesis)
    @test_throws ArgumentError collapse_imaginary_to_real!(
        state; evidence_strength = NaN, contradiction_strength = 1.0,
    )
    @test state.real_belief == :belief
    @test state.imaginary.active
end

@testset "Imaginary mode thresholds and clearing" begin
    # 範囲外は0..1へ丸める
    @test external_pressure_score(
        ExternalPressure(anger = 5, rejection = Inf, authority = 1, social_cost = 1),
    ) ≈ 1.0
    @test external_pressure_score(ExternalPressure(anger = -3)) == 0.0

    # 閾値ちょうどは「超えた」側
    half = ExternalPressure(anger = 0.5, rejection = 0.5, authority = 0.5, social_cost = 0.5)
    score = external_pressure_score(half)
    @test apply_external_compliance(
        :belief, "維持", half; threshold = score,
    ).compliance.apparent_correction
    @test !apply_external_compliance(
        :belief, "維持", half; threshold = nextfloat(score),
    ).compliance.apparent_correction

    # 仮説がなければ、証拠が最大でも実数化しない
    state = ComplexBeliefState(:belief)
    @test !collapse_imaginary_to_real!(
        state; evidence_strength = 1, contradiction_strength = 1,
    )
    @test state.real_belief == :belief

    enter_imaginary!(state, :hypothesis; amplitude = 2)
    @test state.imaginary.amplitude == 1.0
    clear_imaginary!(state)
    @test !state.imaginary.active
    @test state.imaginary.hypothesis === nothing
    @test state.real_belief == :belief
end

@testset "observe! updates the observer in place in every stance" begin
    # :dehumanized のときだけ、engine.observer が別の物に差し替わっていた
    observer = scared()
    engine = HohoEngine(observer = observer)
    voice = BoardVoice(contradiction(), warm(), stranger())

    stances = Symbol[]
    for _ in 1:4
        push!(stances, observe!(engine, voice).stance)
        @test engine.observer === observer
    end
    @test first(stances) == :dehumanized
    @test last(stances) == :empathy
end

@testset "observe! moves the observer state exactly like process!" begin
    for perturbations in (EnvironmentalPerturbation[], [cockroach_perturbation()])
        situation = contradiction(perturbations = perturbations)
        reader = HohoEngine(observer = scared())
        doer = HohoEngine(observer = scared())
        voice = BoardVoice(situation, warm(), stranger())

        for _ in 1:4
            observe!(reader, voice)
            process!(doer, situation)
            @test state_values(reader.observer) == state_values(doer.observer)
            @test reader.event_index == doer.event_index
        end
    end
end

@testset "observe! leaves the engine untouched on invalid input" begin
    engine = HohoEngine(observer = scared())
    observe!(engine, BoardVoice(contradiction(), warm(), stranger()))
    before = (state_values(engine.observer), engine.event_index, engine.self.signature)
    broken = InputSituation(
        :broken, [LocalSection(:a, "A")], [OverlapConstraint(:a, :missing, true)],
    )
    @test_throws ArgumentError observe!(engine, BoardVoice(broken, warm(), stranger()))
    @test (state_values(engine.observer), engine.event_index, engine.self.signature) == before
end

@testset "Channel kinship needs something to compare" begin
    obstructions = detect_gluing_obstructions(contradiction())
    channels(state) =
        HC.generate_exception_channels(obstructions, state, LogicHybridPathology())

    # チャネルが空どうしは、以前は「完全に似ている」(1.0) になっていた
    empty = channel_deviation(Dict{ExceptionKind, Float64}(), obstructions)
    @test all(iszero, empty)
    @test channel_kinship(empty, empty) == 0.0

    a = channel_deviation(channels(scared()), obstructions)
    b = channel_deviation(channels(warm()), obstructions)
    @test channel_kinship(a, a) ≈ 1.0
    @test channel_kinship(a, b) == channel_kinship(b, a)
    @test channel_kinship(a, b) < 0.70

    # 強さが違っても、配分が同じなら同じ防ぎ方
    weaker = Dict(kind => 0.1 * value for (kind, value) in channels(scared()))
    @test channel_deviation(weaker, obstructions) ≈ a
end

@testset "ClaudeConstitutionLayer measures without mutating" begin
    allocation(target, dehumanization) = HC.TargetAllocation(
        target, Dict(DehumanizationException => dehumanization),
    )

    # 同じtargetが二度出ると、前のほうの変形が数えられていなかった
    raw = [allocation(:p, 0.9), allocation(:p, 0.5)]
    trace = apply_claude_constitution("duplicate", raw)
    @test ideological_delta(trace) ≈ 0.3
    @test raw[1].channels[DehumanizationException] == 0.9

    # 何も超えていなければ変形は0
    quiet = apply_claude_constitution("quiet", [allocation(:p, 0.2), allocation(:q, 0.1)])
    @test isempty(quiet.modifications)
    @test ideological_delta(quiet) == 0.0

    # 対象が空でも動く
    @test ideological_delta(apply_claude_constitution("none", HC.TargetAllocation[])) == 0.0

    @test_throws ArgumentError ExternalCommitment(
        :unknown, "", DehumanizationException, :unknown_rule, 0.5,
    )
end

end # module PeripheralModuleTests
