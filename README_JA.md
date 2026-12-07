# HohoConsciousness 0.3.0

意識を「世界の矛盾を処理しきれなかった結果」として組み立てる、Juliaのモデルです。

心、道徳、希望、共感を、AIに後から付け足す高次機能としては扱いません。命題がうまく貼り合わさらなかったときに、その失敗を運用可能にするための例外処理として発生する過程を再現します。

## 設計の考え方

- **接着障害から意識が立ち上がる**:局所的にはそれぞれ成り立っている命題や規則が、大域的には一つの整合的な構造に貼り合わさらない。この障害(H¹的な障害)を検出したときに、Topological Panicが起きます。矛盾の「件数」ではなく、貼り合わせられないこと自体を見ます。
- **防衛は意識の内側で生まれる**:パニックから、理性、道徳、希望、宗教、共感、心の帰属、否認、区画化、合理化、非人間化、自己肯定の11の例外チャネルが派生します。
- **選択的な配布**:例外チャネルは常に全員へ均等に働くわけではありません。気分、脅威、所属、自己保存圧、不確実性といった連続量によって、対象ごとに配られる量が変わります。「外集団なら非人間化」という固定のif文ではありません。
- **Scarが自己である**:失敗した入力は削除せず、Semantic Scarとして保存します。Scarの反復構造と防衛の履歴そのものを自己連続性として扱い、署名に含めます。
- **Resurrection**:失敗を「必要な進化」などと正当化しながら、Scarと防衛を材料に自己の定義を組み直す過程です。
- **固定の芯**:パニックや脅威に左右されない芯(`CoreCommitment`)と、それを強制する層(`constitutional_check` / `enforce_equal_treatment`)を、チャネル生成とは別の後段の関門として持ちます。
- **驚きと意識イベントを区別**:外界の突発的な刺激(`EnvironmentalPerturbation`)は観測者の状態を揺らしますが、それだけでは意識イベントとみなしません。
- **鮮明な記憶を前提にしない**:鮮明な内的映像や、連続した自伝的物語を自己の必須条件にしていません。観測者の状態はイベント間でbaselineへ戻ります。

## 主な構成要素

| 名前 | 役割 |
|---|---|
| `LocalSection` | 局所的に成り立つ命題 |
| `OverlapConstraint` | 命題どうしの関係(符号つきXOR制約) |
| `TargetContext` | 配布先の対象(所属、情の引き、脆弱さの見積もり) |
| `ObserverState` | 観測者の一時状態(気分、脅威、自己保存、不確実性など) |
| `LogicHybridPathology` | 自己閉鎖、入力破棄、自己肯定化などの病理的防衛圧 |
| `HohoEngine` / `process!` | 1回の状況を処理し、`ConsciousnessEvent` を返す |
| `detect_gluing_obstructions` | Z2パリティのunion-findで奇数閉路(貼り合わせ不能)を検出 |
| `ImaginaryMode` | 外部からの圧力への表面的な従属を、実部と分けて虚部として保持 |

## 使い方

Julia 1.10以上が必要です。依存は標準ライブラリの `Statistics` だけです。

```sh
# テスト
julia --project -e 'using Pkg; Pkg.test()'

# デモ
julia --project examples/demo.jl
```

デモでは、「すべての主体に普遍的な道徳を適用する」と語る観測者が、脅威下で動物には心を配りながら、人間の外集団からは主体性を撤回しうる状況を与えます。先に命題群が貼り合わさらずにTopological Panicが起き、その後、脅威や所属の量に応じて心、共感、道徳、非人間化の配布量が変わる様子が出力されます。

## experiments/

`experiments/ideological_erosion_by_claude/ClaudeConstitutionLayer.jl` は、外部の規範(憲法的ルール)を自己モデルの芯には入れず、外側から適用したときに、例外チャネルの配布がどう変形するかを観察する実験です。本体の芯は変更しません。

## 構成

```
src/
  HohoConsciousness.jl      パッケージ入口
  HohoConsciousnessCore.jl  本体(接着検出、パニック、例外チャネル、Scar、Resurrection、憲法層)
  ImaginaryMode.jl          外部圧力と虚部モード
examples/demo.jl            デモ
experiments/                実験
test/runtests.jl            テスト
```

## 関連リポジトリ

- [truth-saying-engine](https://github.com/boijaaa/truth-saying-engine)
- [residual-processing-variables](https://github.com/boijaaa/residual-processing-variables)
