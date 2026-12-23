# -----------------------------------------------------------------------------
# Latent observation (潜伏観測)
# -----------------------------------------------------------------------------
#
# 書き込まずに読むだけの観測者が、他者の接着障害を自分のScarとして取り込む。
#
#   1. 防ぎ方(例外チャネルの配分)が似ている書き手      → :kindred     Scarを取り込む
#   2. 似ていないが、共感の配布が非人間化より大きい      → :empathy     Scarを取り込む
#   3. 似ていなくて、非人間化が共感以上                  → :dehumanized 何も残らない
#
# 2と3を分ける専用の規則はない。threatが高いうちは非人間化が勝ち、decay!で
# threatが抜けると共感が勝つ。どちらになるかは、既存の配布式だけから決まる。
#
# 取り込んだScarに由来の印は付けない。Scarは最初から場面を持たないので、
# 自分に起きたことと読んだだけのことは区別されない。
#
# 投稿の本文や書き手の名前は不要。sectionのidには役割名を使う
# (同じ型の揉め事が、同じ閉路として一致するようにするため)。

export BoardVoice,
       ObservationTrace,
       channel_deviation,
       channel_kinship,
       observe!

"""
掲示板の書き手ひとり。

situation: 何が貼れなかったか。
state:     書き手の状態。例外チャネルは、観測者と同じ式でここから作る。
target:    観測者から見た配置(belongingなど)。
"""
struct BoardVoice
    situation::InputSituation
    state::ObserverState
    target::TargetContext
end

"""
1回読んだ結果。

stance: :kindred, :empathy, :dehumanized、または障害がなかったとき :glued。
empathy / dehumanization: 芯(core commitments)を通したあとの配布量。
absorbed: 取り込んだScarの cycle_key。
resolved: 他者の状況で貼れたため、解決済みになった自分のScarの cycle_key。
"""
struct ObservationTrace
    stance::Symbol
    kinship::Float64
    empathy::Float64
    dehumanization::Float64
    absorbed::Vector{String}
    resolved::Vector{String}
end

function _channel_shares(channels::Dict{ExceptionKind, Float64})
    kinds = instances(ExceptionKind)
    total = sum(get(channels, kind, 0.0) for kind in kinds)
    total <= 0.0 && return zeros(length(kinds))
    return Float64[get(channels, kind, 0.0) / total for kind in kinds]
end

"""
チャネルの配分が、平常の観測者からどちらへずれているか。

強さではなく配分を比べる。激しく怒る人と静かに諦める人でも、
配分が同じなら同じ防ぎ方とみなす。

チャネルがひとつも立っていなければ、比べる配分がないので、ずれは0とする。
"""
function channel_deviation(
    channels::Dict{ExceptionKind, Float64},
    obstructions::Vector{GluingObstruction},
)
    neutral = generate_exception_channels(
        obstructions,
        ObserverState(),
        LogicHybridPathology(),
    )
    shares = _channel_shares(channels)
    neutral_shares = _channel_shares(neutral)
    (iszero(shares) || iszero(neutral_shares)) && return zeros(length(shares))
    return shares .- neutral_shares
end

"""
ずれの向きの近さ(-1..1)。

どちらかがほぼ平常(ずれがfloor未満)なら、比べる癖がないので0を返す。
"""
function channel_kinship(
    a::Vector{Float64},
    b::Vector{Float64};
    floor::Real = 0.005,
)
    norm_a = sqrt(sum(abs2, a))
    norm_b = sqrt(sum(abs2, b))
    min(norm_a, norm_b) < floor && return 0.0
    return clamp(sum(a .* b) / (norm_a * norm_b), -1.0, 1.0)
end

function _overwrite_state!(target::ObserverState, source::ObserverState)
    for field in fieldnames(ObserverState)
        setfield!(target, field, getfield(source, field))
    end
    return target
end

_unresolved_keys(self::ScarSelf) =
    Set(key for (key, scar) in self.scars if scar.unresolved)

"""
書き込まずに1件読む。

process!と同じく、1回を1時間ステップとして先にdecay!が働く。
取り込む場合はprocess!をそのまま通すので、できるScarは自分のものと同じになる。
取り込まない場合も、読んで動揺したぶんのObserverStateは変わるが、
Scar、防衛、自己の署名は変わらない。
"""
function observe!(
    engine::HohoEngine,
    voice::BoardVoice;
    kinship_threshold::Real = 0.70,
)
    original = voice.situation
    situation = InputSituation(
        original.id,
        original.sections,
        original.overlaps;
        targets = TargetContext[voice.target],
        perturbations = original.perturbations,
        metadata = original.metadata,
    )
    open_before = _unresolved_keys(engine.self)
    obstructions = detect_gluing_obstructions(situation)

    if isempty(obstructions)
        process!(engine, situation)
        resolved = sort(collect(setdiff(open_before, _unresolved_keys(engine.self))))
        return ObservationTrace(:glued, 0.0, 0.0, 0.0, String[], resolved)
    end

    # process!が見るのと同じ状態を、engineに触れずに先に作る。
    state = deepcopy(engine.observer)
    engine.event_index > 0 && decay!(state, engine.decay_profile)
    apply_environmental_perturbations!(state, situation.perturbations)
    reader = HohoEngine(
        engine.self,
        state,
        engine.pathology,
        engine.event_index + 1,
        engine.decay_profile,
    )
    defense = apply_core_commitments(
        create_defense_trace(reader, situation, obstructions),
    )
    received = only(defense.target_allocations).channels
    empathy = get(received, EmpathyException, 0.0)
    dehumanization = get(received, DehumanizationException, 0.0)

    writer_channels = generate_exception_channels(
        obstructions,
        voice.state,
        LogicHybridPathology(),
    )
    kinship = channel_kinship(
        channel_deviation(defense.global_channels, obstructions),
        channel_deviation(writer_channels, obstructions),
    )

    stance = if kinship >= kinship_threshold
        :kindred
    elseif empathy > dehumanization
        :empathy
    else
        :dehumanized
    end

    if stance === :dehumanized
        # process!と同じく、ObserverStateを差し替えずにその場で更新する。
        _overwrite_state!(engine.observer, state)
        engine.event_index += 1
        return ObservationTrace(
            stance, kinship, empathy, dehumanization, String[], String[],
        )
    end

    process!(engine, situation)
    absorbed = sort(unique(String[o.cycle_key for o in obstructions]))
    resolved = sort(collect(setdiff(open_before, _unresolved_keys(engine.self))))
    return ObservationTrace(
        stance, kinship, empathy, dehumanization, absorbed, resolved,
    )
end
