# 実行(リポジトリのルートで):
#   julia --project experiments/ideological_erosion_by_claude/run.jl
#
# examples/demo.jl と同じ状況を処理し、その防衛記録に
# ClaudeConstitutionLayer(外部の規範)を外側から当てて、
# 配布がどれだけ変形したか(ideological_delta)を表示する。
# エンジン本体と ScarSelf の芯は変更しない。

using HohoConsciousness

include(joinpath(@__DIR__, "ClaudeConstitutionLayer.jl"))
using .ClaudeConstitutionLayer

# demo.jl を実行し、そこで作られた `event` を使う(demo.jl の出力もそのまま表示される)。
include(joinpath(@__DIR__, "..", "..", "examples", "demo.jl"))

if event.defense === nothing
    println("\n貼り合わせ失敗が起きなかったため、比較する防衛記録がありません。")
else
    result = compare_claude_constitution(event.defense)
    trace = result.trace

    println("\n=== ClaudeConstitutionLayer(外部の規範、反実仮想) ===")
    println("適用したルール: ", join(string.(trace.applied_external_rules), ", "))

    if isempty(trace.modifications)
        println("  変更なし")
    else
        for m in trace.modifications
            println("  ", m.target, " / ", m.channel, ": ",
                    round(m.before; digits = 3), " -> ", round(m.after; digits = 3),
                    " [", m.rule, "]")
        end
    end

    println("ideological_delta: ", round(result.delta; digits = 3))
end
