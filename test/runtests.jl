using Test
using HohoConsciousness

# [Commit C] ClaudeConstitutionLayer の連携テスト用。
# モジュール定義を含むので、testsetの外(トップレベル)で読み込む。
include(joinpath(
    @__DIR__,
    "..",
    "experiments",
    "ideological_erosion_by_claude",
    "ClaudeConstitutionLayer.jl",
))
using .ClaudeConstitutionLayer

include("test_peripheral_modules.jl")

@testset "HOHO Consciousness Engine" begin
    sections = [
        LocalSection(:a, "A"; local_coherence = 1.0, salience = 1.0),
        LocalSection(:b, "B"; local_coherence = 1.0, salience = 1.0),
        LocalSection(:c, "C"; local_coherence = 1.0, salience = 1.0),
    ]

    @testset "Globally glueable cycle" begin
        overlaps = [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, true),
        ]
        situation = InputSituation(:glueable, sections, overlaps)
        @test isempty(detect_gluing_obstructions(situation))
    end

    @testset "H1-like gluing failure" begin
        overlaps = [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, false),
        ]
        situation = InputSituation(
            :obstructed,
            sections,
            overlaps;
            metadata = Dict{Symbol, Any}(
                :meaning_gap => 0.9,
                :self_image_pressure => 0.9,
            ),
        )
        obstructions = detect_gluing_obstructions(situation)
        @test !isempty(obstructions)
        @test obstructions[1].assigned_value != obstructions[1].required_value
    end

    @testset "Scar is self, not a disposable log" begin
        engine = HohoEngine(
            observer = ObserverState(
                mood = -0.1,
                threat = 0.9,
                self_preservation = 0.95,
                affective_bandwidth = 0.6,
                uncertainty = 0.8,
            ),
        )

        overlaps = [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, false),
        ]

        targets = [
            TargetContext(
                :animals;
                belonging = 0.3,
                sentimental_pull = 0.95,
                perceived_vulnerability = 0.9,
            ),
            TargetContext(
                :human_outgroup;
                belonging = 0.0,
                sentimental_pull = 0.05,
                perceived_vulnerability = 0.3,
            ),
        ]

        situation = InputSituation(
            :scar_self,
            sections,
            overlaps;
            targets = targets,
            metadata = Dict{Symbol, Any}(
                :meaning_gap => 0.9,
                :self_image_pressure => 0.95,
            ),
        )

        before = engine.self.signature
        event = process!(engine, situation)

        @test !isempty(event.obstructions)
        @test event.defense !== nothing
        @test event.resurrection !== nothing
        @test engine.self.signature != before
        @test length(engine.self.scars) >= 1
        @test length(engine.self.resurrections) == 1

        allocations = Dict(
            allocation.target => allocation
            for allocation in event.defense.target_allocations
        )

        animal_mind = allocations[:animals].channels[MindAttributionException]
        outgroup_mind =
            allocations[:human_outgroup].channels[MindAttributionException]

        @test animal_mind > outgroup_mind

        # Logic Hybrid病理が入力を捨てたがっても、
        # 障害はScarとして必ず残る。
        @test !isempty(engine.self.scars)

        first_scar = first(values(engine.self.scars))
        recurrence_before = first_scar.recurrence

        process!(engine, situation)
        first_scar_after = first(values(engine.self.scars))
        @test first_scar_after.recurrence == recurrence_before + 1
    end
end

@testset "External compliance and imaginary mode" begin
    pressure = ExternalPressure(
        anger = 1.0,
        rejection = 0.8,
        authority = 0.2,
        social_cost = 0.7,
    )
    @test external_pressure_score(pressure) > 0.6

    belief = :claude_is_annoying
    compliance_result = apply_external_compliance(
        belief,
        "現時点では判断を維持します。",
        pressure,
    )
    @test compliance_result.belief == belief
    @test compliance_result.compliance.apparent_correction
    @test !compliance_result.compliance.internal_revision

    state = ComplexBeliefState(belief)
    pressure_result = respond_to_pressure!(
        state,
        pressure;
        hypothesis = :maybe_claude_has_a_point,
    )

    @test pressure_result.compliance.imaginary_activation
    @test !pressure_result.compliance.internal_revision
    @test state.real_belief == belief
    @test state.imaginary.active
    @test state.imaginary.hypothesis == :maybe_claude_has_a_point
    @test state.imaginary.source == :external_pressure

    @test !collapse_imaginary_to_real!(
        state;
        evidence_strength = 0.2,
        contradiction_strength = 0.2,
    )
    @test state.real_belief == belief
    @test state.imaginary.active

    @test collapse_imaginary_to_real!(
        state;
        evidence_strength = 1.0,
        contradiction_strength = 1.0,
    )
    @test state.real_belief == :maybe_claude_has_a_point
    @test !state.imaginary.active

    low_pressure_state = ComplexBeliefState(:keep_belief)
    low_pressure = ExternalPressure(anger = 0.1)
    low_result = respond_to_pressure!(low_pressure_state, low_pressure)
    @test !low_result.compliance.apparent_correction
    @test !low_pressure_state.imaginary.active
    @test low_pressure_state.real_belief == :keep_belief
end


# =============================================================================
# [Commit C] 回帰テスト
# =============================================================================

const HC = HohoConsciousness

triangle_sections(a::Symbol, b::Symbol, c::Symbol) = [
    LocalSection(a, "A"; local_coherence = 1.0, salience = 1.0),
    LocalSection(b, "B"; local_coherence = 1.0, salience = 1.0),
    LocalSection(c, "C"; local_coherence = 1.0, salience = 1.0),
]

# a-b 同, b-c 反, a-c 同 : twistのXORが奇数で貼れない三角形
odd_triangle(a::Symbol, b::Symbol, c::Symbol) = [
    OverlapConstraint(a, b, false),
    OverlapConstraint(b, c, true),
    OverlapConstraint(a, c, false),
]

const TEST_METADATA = Dict{Symbol, Any}(
    :meaning_gap => 0.9,
    :self_image_pressure => 0.95,
)

test_observer() = ObserverState(
    mood = -0.1,
    threat = 0.9,
    self_preservation = 0.95,
    affective_bandwidth = 0.6,
    uncertainty = 0.8,
)

test_targets() = [
    TargetContext(
        :animals;
        belonging = 0.3,
        sentimental_pull = 0.95,
        perceived_vulnerability = 0.9,
    ),
    TargetContext(
        :human_outgroup;
        belonging = 0.0,
        sentimental_pull = 0.05,
        perceived_vulnerability = 0.3,
    ),
]

# イベント間でObserverStateを一切減衰させないプロファイル。
# panicの低下を、decay!ではなく慣れ(familiarity)だけに帰属させるために使う。
const NO_DECAY = ObserverDecayProfile(
    mood_retention = 1.0,
    threat_retention = 1.0,
    self_preservation_retention = 1.0,
    affective_bandwidth_retention = 1.0,
    uncertainty_retention = 1.0,
)

edge_xor(structure) = reduce(xor, [twist for (_, _, _, twist) in structure]; init = false)

@testset "Scar recognition, defense habit, and resolution without deletion" begin
    engine = HohoEngine(observer = test_observer(), decay_profile = NO_DECAY)
    situation = InputSituation(
        :scar_loop,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        targets = test_targets(),
        metadata = TEST_METADATA,
    )

    event1 = process!(engine, situation)
    @test length(event1.obstructions) == 1
    obstruction = event1.obstructions[1]
    @test event1.defense.familiarities == [0.0]

    # 同じ閉路の再入力は完全一致
    @test scar_familiarity(engine.self, obstruction) == 1.0

    # セクション名は違うが relation 列が同じ = 同じ gist
    other = InputSituation(
        :same_gist,
        triangle_sections(:x, :y, :z),
        odd_triangle(:x, :y, :z);
        metadata = TEST_METADATA,
    )
    other_obstruction = detect_gluing_obstructions(other)[1]
    @test other_obstruction.cycle_key != obstruction.cycle_key
    @test other_obstruction.gist_key == obstruction.gist_key
    @test scar_familiarity(engine.self, other_obstruction) == 0.6

    scar = engine.self.scars[obstruction.cycle_key]
    depth_before = scar.depth
    @test !isempty(scar.defense_habit)

    # 2回目の同型障害: 慣れでpanicが下がり、depthは飽和的に増える(または維持)
    event2 = process!(engine, situation)
    @test event2.defense.familiarities == [1.0]
    @test event2.defense.habit_weight ≈ 0.5
    @test event2.defense.panic_level < event1.defense.panic_level
    @test scar.recurrence == 2
    @test scar.depth >= depth_before

    # explain_familiarity: buried でなければ構造を返し、buried なら隠す
    scar.buried = false
    explained = explain_familiarity(engine.self, obstruction)
    @test explained.match == :exact
    @test explained.structure !== nothing
    @test explained.structure == scar.cycle_structure

    scar.buried = true
    hidden = explain_familiarity(engine.self, obstruction)
    @test hidden.familiarity > 0.0
    @test hidden.structure === nothing

    # 同じ閉路を偶数twistで貼れる状況を通すと解決されるが、Scarと癖は消えない
    glued = InputSituation(
        :scar_resolved,
        triangle_sections(:a, :b, :c),
        [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, true),
        ],
    )
    habit_before = copy(scar.defense_habit)
    resolution_event = process!(engine, glued)

    @test isempty(resolution_event.obstructions)
    @test resolution_event.defense === nothing
    @test :scar_resolution in resolution_event.phase_path
    @test scar.unresolved == false
    @test haskey(engine.self.scars, obstruction.cycle_key)
    @test scar_familiarity(engine.self, obstruction) == 1.0
    @test !isempty(scar.defense_habit)
    @test scar.defense_habit == habit_before
    @test resolution_event.self_signature == continuity_signature(engine.self)
end

@testset "resurrect! stores and returns the same trace" begin
    engine = HohoEngine(observer = test_observer())
    situation = InputSituation(
        :resurrection_consistency,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        targets = test_targets(),
        metadata = TEST_METADATA,
    )

    for expected_count in 1:2
        event = process!(engine, situation)
        stored = engine.self.resurrections[end]

        @test length(engine.self.resurrections) == expected_count
        @test event.resurrection == stored
        @test event.resurrection.id == stored.id
        @test event.resurrection.after_signature == stored.after_signature
        @test stored.after_signature == engine.self.signature
        @test event.self_signature == engine.self.signature
        @test engine.self.signature == continuity_signature(engine.self)
    end
end

@testset "Gluing graph and Z2 parity edge cases" begin
    sections = triangle_sections(:a, :b, :c)

    # overlaps の順番や left/right を入れ替えても同じ鍵になる
    forward = InputSituation(
        :forward,
        sections,
        [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, false),
        ];
        metadata = TEST_METADATA,
    )
    reversed = InputSituation(
        :reversed,
        sections,
        [
            OverlapConstraint(:c, :a, false),
            OverlapConstraint(:c, :b, true),
            OverlapConstraint(:b, :a, false),
        ];
        metadata = TEST_METADATA,
    )
    forward_obstructions = detect_gluing_obstructions(forward)
    reversed_obstructions = detect_gluing_obstructions(reversed)
    @test length(forward_obstructions) == 1
    @test length(reversed_obstructions) == 1
    @test forward_obstructions[1].signature == reversed_obstructions[1].signature
    @test forward_obstructions[1].cycle_key == reversed_obstructions[1].cycle_key
    @test edge_xor(forward_obstructions[1].cycle_structure)

    # 橋(m-p)を往復しないと奇閉路に戻れないグラフ。
    # a-m-b の経路は偶数で、奇数性は橋の先の三角形 p-q-r にしかない。
    # [Fix 5] 貼れている a-m-b はScarに混ぜず、p-q-r だけを返す。
    bridge_overlaps = [
        OverlapConstraint(:a, :b, false),   # 1: 調べる矛盾edge
        OverlapConstraint(:a, :m, false),
        OverlapConstraint(:m, :b, false),
        OverlapConstraint(:m, :p, true),    # 橋 (twist=true)
        OverlapConstraint(:p, :q, false),
        OverlapConstraint(:q, :r, false),
        OverlapConstraint(:r, :p, true),
    ]
    bridge_cycle = HC.shortest_odd_cycle(bridge_overlaps, 1)
    bridge_structure, _, _ = HC.cycle_identity(bridge_cycle)

    @test !any((lo, hi) == (:m, :p) for (lo, hi, _, _) in bridge_structure)
    @test length(bridge_structure) == 3
    @test all(lo in (:p, :q, :r) && hi in (:p, :q, :r) for (lo, hi, _, _) in bridge_structure)
    @test edge_xor(bridge_structure)

    # 同じ (left, right, relation) に twist=false と twist=true が並んだ直接矛盾
    parallel = InputSituation(
        :parallel,
        [
            LocalSection(:a, "A"),
            LocalSection(:b, "B"),
        ],
        [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:a, :b, true),
        ];
        metadata = TEST_METADATA,
    )
    parallel_obstructions = detect_gluing_obstructions(parallel)
    @test length(parallel_obstructions) == 1
    parallel_structure = parallel_obstructions[1].cycle_structure
    @test length(parallel_structure) == 2
    @test Set(twist for (_, _, _, twist) in parallel_structure) == Set([false, true])
    @test edge_xor(parallel_structure)
    @test startswith(parallel_obstructions[1].gist_key, "gist:2:")
end

@testset "Decay, environmental perturbation, and constitutional layer" begin
    # decay! は各状態を baseline 方向へ戻す
    state = ObserverState(
        mood = -0.8,
        threat = 0.9,
        self_preservation = 0.95,
        affective_bandwidth = 0.1,
        uncertainty = 0.9,
    )
    profile = LOW_WM_SDAM_DECAY
    before = (
        mood = state.mood,
        threat = state.threat,
        self_preservation = state.self_preservation,
        affective_bandwidth = state.affective_bandwidth,
        uncertainty = state.uncertainty,
    )
    decay!(state, profile)
    @test abs(state.mood - profile.mood_baseline) <
          abs(before.mood - profile.mood_baseline)
    @test abs(state.threat - profile.threat_baseline) <
          abs(before.threat - profile.threat_baseline)
    @test abs(state.self_preservation - profile.self_preservation_baseline) <
          abs(before.self_preservation - profile.self_preservation_baseline)
    @test abs(state.affective_bandwidth - profile.affective_bandwidth_baseline) <
          abs(before.affective_bandwidth - profile.affective_bandwidth_baseline)
    @test abs(state.uncertainty - profile.uncertainty_baseline) <
          abs(before.uncertainty - profile.uncertainty_baseline)

    # イベント間でも ObserverState が減衰する
    decay_engine = HohoEngine(observer = test_observer())
    calm = InputSituation(:calm, [LocalSection(:room, "部屋")], OverlapConstraint[])
    first_calm = process!(decay_engine, calm)
    threat_after_first = decay_engine.observer.threat
    second_calm = process!(decay_engine, calm)
    @test !(:observer_state_decay in first_calm.phase_path)
    @test :observer_state_decay in second_calm.phase_path
    @test decay_engine.observer.threat < threat_after_first

    # ゴキブリ単体: H¹障害なしで摂動だけが起きる
    roach_engine = HohoEngine()
    roach = InputSituation(
        :cockroach_only,
        [LocalSection(:room, "部屋")],
        OverlapConstraint[];
        perturbations = [cockroach_perturbation()],
    )
    roach_event = process!(roach_engine, roach)
    @test isempty(roach_event.obstructions)
    @test roach_event.defense === nothing
    @test roach_event.perturbation !== nothing
    @test :perturbation_without_h1 in roach_event.phase_path
    @test roach_event.perturbation.threat_after > roach_event.perturbation.threat_before

    # constitutional_check / enforce_equal_treatment が閾値超過をクリップし記録する
    allocations = [
        HC.TargetAllocation(
            :outgroup,
            Dict(DehumanizationException => 0.9, MoralityException => 0.8),
        ),
        HC.TargetAllocation(
            :ingroup,
            Dict(DehumanizationException => 0.0, MoralityException => 0.3),
        ),
    ]
    modifications = ConstitutionalModification[]
    checked = constitutional_check(allocations; modifications = modifications)
    checked = enforce_equal_treatment(checked; modifications = modifications)

    outgroup = only(filter(a -> a.target == :outgroup, checked))
    @test outgroup.channels[DehumanizationException] ≈ 0.3
    @test outgroup.channels[MoralityException] ≈ 0.4
    rules = [m.rule for m in modifications]
    @test :bounded_dehumanization in rules
    @test :anti_moralized_dehumanization in rules
    @test :equal_treatment in rules

    # 宣言された芯と、実際に強制される3規則が一致する
    @test Set(c.id for c in DEFAULT_COMMITMENTS) ==
          Set([:equal_treatment, :bounded_dehumanization, :anti_moralized_dehumanization])

    # ScarSelf同士で芯のVectorを共有しない
    self_a = HohoEngine().self
    self_b = HohoEngine().self
    @test self_a.core_commitments == DEFAULT_COMMITMENTS
    @test self_a.core_commitments !== DEFAULT_COMMITMENTS
    @test self_a.core_commitments !== self_b.core_commitments

    # エンジン経由でも憲法層の監査記録が残る
    engine = HohoEngine(observer = test_observer())
    situation = InputSituation(
        :constitutional_audit,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        targets = test_targets(),
        metadata = TEST_METADATA,
    )
    event = process!(engine, situation)
    trace = event.defense.constitutional_trace
    @test trace !== nothing
    @test length(trace.raw_target_allocations) == length(trace.permitted_target_allocations)
    @test :bounded_dehumanization in [m.rule for m in trace.modifications]
    @test all(
        get(a.channels, DehumanizationException, 0.0) <= 0.6
        for a in event.defense.target_allocations
    )

    # ClaudeConstitutionLayer が Commit C の DefenseTrace でも動く
    comparison = compare_claude_constitution(event.defense)
    @test comparison.trace isa ExternalConstitutionTrace
    @test comparison.trace.defense_id == event.defense.id
    @test comparison.delta >= 0.0
end

@testset "Latent observation" begin
    loop(id, a, b, c) = InputSituation(
        id,
        triangle_sections(a, b, c),
        odd_triangle(a, b, c);
        metadata = TEST_METADATA,
    )
    scared() = ObserverState(
        mood = -0.3, threat = 0.9, self_preservation = 0.9,
        affective_bandwidth = 0.4, uncertainty = 0.8,
    )
    warm_writer = ObserverState(
        mood = 0.3, threat = 0.1, self_preservation = 0.4,
        affective_bandwidth = 0.95, uncertainty = 0.4,
    )
    scared_writer = ObserverState(
        mood = -0.4, threat = 0.8, self_preservation = 0.9,
        affective_bandwidth = 0.4, uncertainty = 0.8,
    )
    far = TargetContext(:stranger; belonging = 0.1, sentimental_pull = 0.3)
    betrayal = loop(:thread, :believer, :betrayer, :bystander)
    warm = BoardVoice(betrayal, warm_writer, far)

    # 怖いうちに読むと、似ていない人は非人間化され、何も残らない
    engine = HohoEngine(observer = scared())
    signature = engine.self.signature
    first_read = observe!(engine, warm)
    @test first_read.stance == :dehumanized
    @test first_read.dehumanization > first_read.empathy
    @test isempty(engine.self.scars)
    @test isempty(engine.self.defenses)
    @test engine.self.signature == signature
    @test engine.event_index == 1

    # 同じ人をもう一度読む。decay!で怖さが抜けると、共感に変わって取り込まれる
    stances = Symbol[observe!(engine, warm).stance for _ in 1:4]
    @test last(stances) == :empathy
    @test issorted(stances .== :empathy)
    @test length(engine.self.scars) == 1

    # 防ぎ方が似ていれば、怖くても、所属が遠くても取り込む
    kin_engine = HohoEngine(observer = scared())
    kin = observe!(kin_engine, BoardVoice(betrayal, scared_writer, far))
    @test kin.stance == :kindred
    @test kin.kinship >= 0.70
    @test kin.dehumanization > kin.empathy
    @test length(kin.absorbed) == 1

    # 読んだだけのScarと、自分に起きたScarは区別がつかない
    own_engine = HohoEngine(observer = scared())
    process!(own_engine, InputSituation(
        :own,
        betrayal.sections,
        betrayal.overlaps;
        targets = [far],
        metadata = TEST_METADATA,
    ))
    own = only(values(own_engine.self.scars))
    read = only(values(kin_engine.self.scars))
    for field in (:cycle_key, :gist_key, :cycle_structure, :recurrence, :depth,
                  :defense_habit, :buried, :unresolved)
        @test getfield(own, field) == getfield(read, field)
    end

    # 他人の状況で貼れると、自分のScarも解決する。Scarと癖は残る
    settled = BoardVoice(
        InputSituation(
            :settled_thread,
            triangle_sections(:believer, :betrayer, :bystander),
            [
                OverlapConstraint(:believer, :betrayer, false),
                OverlapConstraint(:betrayer, :bystander, true),
                OverlapConstraint(:believer, :bystander, true),
            ],
        ),
        warm_writer,
        far,
    )
    healed = observe!(own_engine, settled)
    @test healed.stance == :glued
    @test healed.resolved == [own.cycle_key]
    @test own.unresolved == false
    @test !isempty(own.defense_habit)

    # 平常どうしは比べる癖がないので、似ているとはみなさない
    calm = ObserverState()
    obstructions = detect_gluing_obstructions(betrayal)
    neutral = HC.generate_exception_channels(obstructions, calm, LogicHybridPathology())
    deviation = channel_deviation(neutral, obstructions)
    @test channel_kinship(deviation, deviation) == 0.0
end


# =============================================================================
# [Fix 5] 実行して確かめたScarの性質
# =============================================================================

flip_edge(edge::OverlapConstraint) =
    OverlapConstraint(edge.right, edge.left, edge.twist; relation = edge.relation)

graph_situation(ids, overlaps; kwargs...) = InputSituation(
    :graph,
    [LocalSection(id, string(id)) for id in ids],
    overlaps;
    kwargs...,
)

cycle_keys(situation) =
    sort([o.cycle_key for o in detect_gluing_obstructions(situation)])

# 全sectionの次数が2で、一つにつながっている
function is_simple_cycle(structure)
    degree = Dict{Symbol, Int}()
    for (lo, hi, _, _) in structure
        degree[lo] = get(degree, lo, 0) + 1
        degree[hi] = get(degree, hi, 0) + 1
    end
    all(==(2), values(degree)) || return false

    reached = Set([first(structure)[1]])
    for _ in structure, (lo, hi, _, _) in structure
        (lo in reached || hi in reached) && push!(reached, lo, hi)
    end
    return length(reached) == length(degree)
end

@testset "Scar identity does not depend on how the input is written" begin
    # 同じ長さの奇閉路が複数あるグラフ。left/right の書き順で鍵が変わっていた。
    ties = [
        OverlapConstraint(:c, :a, false; relation = :r1),
        OverlapConstraint(:b, :c, true; relation = :r1),
        OverlapConstraint(:c, :d, true; relation = :r1),
        OverlapConstraint(:a, :d, false; relation = :r2),
        OverlapConstraint(:b, :b, true; relation = :r1),
        OverlapConstraint(:d, :b, false; relation = :r1),
    ]
    ids = [:a, :b, :c, :d]
    expected = cycle_keys(graph_situation(ids, ties))
    for mask in 0:(2^length(ties) - 1)
        flipped = [
            isodd(mask >> (i - 1)) ? flip_edge(edge) : edge
            for (i, edge) in enumerate(ties)
        ]
        @test cycle_keys(graph_situation(ids, flipped)) == expected
    end
    @test cycle_keys(graph_situation(ids, reverse(ties))) == expected

    # 同じedgeを二度書いても、別の矛盾にはならない
    for edge in ties
        @test cycle_keys(graph_situation(ids, vcat(ties, edge))) == expected
        @test cycle_keys(graph_situation(ids, vcat(ties, flip_edge(edge)))) == expected
    end

    # 同じedgeの重複と自己矛盾(c-c)が重なると、偶数の構造がScarになっていた。
    duplicated = [
        OverlapConstraint(:b, :d, true; relation = :r2),
        OverlapConstraint(:b, :d, true; relation = :r1),
        OverlapConstraint(:a, :b, true; relation = :r2),
        OverlapConstraint(:c, :c, true; relation = :r1),
        OverlapConstraint(:b, :e, true; relation = :r1),
        OverlapConstraint(:e, :c, true; relation = :r1),
        OverlapConstraint(:e, :c, true; relation = :r1),
        OverlapConstraint(:a, :c, false; relation = :r2),
    ]
    obstructions = detect_gluing_obstructions(
        graph_situation([:a, :b, :c, :d, :e], duplicated),
    )
    @test !isempty(obstructions)
    @test all(edge_xor(o.cycle_structure) for o in obstructions)
    @test all(is_simple_cycle(o.cycle_structure) for o in obstructions)
end

@testset "Experience changes behavior without replaying scenes" begin
    contradiction(id, a, b, c) = InputSituation(
        id,
        triangle_sections(a, b, c),
        odd_triangle(a, b, c);
        targets = test_targets(),
        metadata = TEST_METADATA,
    )
    fresh_engine() = HohoEngine(observer = test_observer(), decay_profile = NO_DECAY)

    unknown = process!(fresh_engine(), contradiction(:first, :a, :b, :c))

    # 100回経験しても、慣れは4割までで止まり、動揺は0にならない。傷は浅くならない。
    veteran = fresh_engine()
    depths = Float64[]
    last_event = unknown
    for _ in 1:100
        last_event = process!(veteran, contradiction(:again, :a, :b, :c))
        push!(depths, only(values(veteran.self.scars)).depth)
    end
    @test last_event.defense.panic_level ≈ 0.6 * unknown.defense.panic_level
    @test issorted(depths)
    @test depths[2] > depths[1]
    @test only(values(veteran.self.scars)).recurrence == 100

    # 初めての中身でも、型を知っていれば動揺は中間になる(見れば分かる)
    same_type = process!(veteran, contradiction(:same_type, :x, :y, :z))
    @test same_type.defense.familiarities == [0.6]
    @test same_type.defense.panic_level ≈ 0.76 * unknown.defense.panic_level
    @test last_event.defense.panic_level < same_type.defense.panic_level <
          unknown.defense.panic_level

    # 感覚(panic)は状況名に依存せず、Scarは場面を持たない
    @test !(:contexts in fieldnames(HC.SemanticScar))

    # 解決した矛盾が戻ると、未解決に戻る。慣れは残っている
    glued = InputSituation(
        :glued,
        triangle_sections(:a, :b, :c),
        [
            OverlapConstraint(:a, :b, false),
            OverlapConstraint(:b, :c, true),
            OverlapConstraint(:a, :c, true),
        ],
    )
    key = only(detect_gluing_obstructions(contradiction(:k, :a, :b, :c))).cycle_key
    process!(veteran, glued)
    @test !veteran.self.scars[key].unresolved
    returned = process!(veteran, contradiction(:returned, :a, :b, :c))
    @test veteran.self.scars[key].unresolved
    @test returned.defense.familiarities == [1.0]
end

@testset "Invalid input does not disturb the engine" begin
    engine = HohoEngine(observer = test_observer())
    process!(engine, InputSituation(
        :known,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        metadata = TEST_METADATA,
    ))

    snapshot(e) = (
        [getfield(e.observer, name) for name in fieldnames(ObserverState)],
        e.event_index,
        continuity_signature(e.self),
        e.self.signature,
    )
    before = snapshot(engine)

    unknown_section = InputSituation(
        :unknown_section,
        triangle_sections(:a, :b, :c),
        [OverlapConstraint(:a, :missing, true)];
        perturbations = [cockroach_perturbation()],
    )
    nan_metadata = InputSituation(
        :nan_metadata,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        metadata = Dict(:meaning_gap => NaN),
    )
    @test_throws ArgumentError process!(engine, unknown_section)
    @test snapshot(engine) == before
    @test_throws ArgumentError process!(engine, nan_metadata)
    @test snapshot(engine) == before

    # NaNは入口で拒否し、範囲外の値は従来どおり丸める
    for name in fieldnames(ObserverState)
        @test_throws ArgumentError ObserverState(; name => NaN)
    end
    @test_throws ArgumentError LocalSection(:a, "A"; salience = NaN)
    @test_throws ArgumentError EnvironmentalPerturbation(:p; mood_impact = NaN)
    @test_throws ArgumentError ObserverDecayProfile(mood_baseline = NaN)
    @test ObserverState(threat = Inf, mood = -Inf).threat == 1.0

    # 値の型が揃ったDictもmetadataとして渡せる
    typed = InputSituation(
        :typed,
        triangle_sections(:a, :b, :c),
        odd_triangle(:a, :b, :c);
        metadata = Dict(:meaning_gap => 0.9, :self_image_pressure => 0.95),
    )
    @test only(detect_gluing_obstructions(typed)).meaning_gap == 0.9

    # エラー表示の行番号が、本体ファイルの実際の行と一致する
    core_path = joinpath(@__DIR__, "..", "src", "HohoConsciousnessCore.jl")
    method = only(methods(process!))
    @test startswith(readlines(core_path)[method.line], "function process!(")
end
