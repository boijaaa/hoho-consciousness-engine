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
| `BoardVoice` / `observe!` | 潜伏観測。書き込まずに読み、他者のScarを取り込む |

## 使い方

Julia 1.10以上が必要です。依存は標準ライブラリの `Statistics` だけです。

```sh
# テスト
julia --project -e 'using Pkg; Pkg.test()'

# デモ
julia --project examples/demo.jl
```

デモでは、「すべての主体に普遍的な道徳を適用する」と語る観測者に、脅威の強い状況を与えます。命題群が貼り合わさらずにTopological Panicが起きると、観測者は動物に対して、人間の外集団のおよそ2倍の心の帰属と共感を配ります(心の帰属0.44と0.23、共感0.17と0.08)。非人間化はどちらに対しても上限近くまで高まります(0.68と0.73)。ただし固定の芯(`bounded_dehumanization`)が、どちらも0.6で止めます。

各チャネルの係数は、SNSでの観察をもとに置いた設計値で、データにフィットさせたものではありません。

## 潜伏観測

`observe!` は、掲示板などを書き込まずに読む観測者のモデルです。書き手ごとに、次のどれかになります。

| 結果 | 条件 | Scar |
|---|---|---|
| `:kindred` | 例外チャネルの配分のずれ方が似ている | 取り込む |
| `:empathy` | 似ていないが、共感の配布が非人間化より大きい | 取り込む |
| `:dehumanized` | 似ていなくて、非人間化が共感以上 | 残らない |

下の2つを分ける専用の規則はありません。脅威が高いうちは非人間化が勝ち、`decay!` で脅威が抜けると共感が勝ちます。
取り込んだScarに由来の印は付かず、自分に起きたものと区別されません。

入力は手で書きます。投稿の取得や、本文からの自動抽出はしません。
`kinship_threshold = 0.70` は設計値で、データに合わせたものではありません。

## experiments/

`experiments/ideological_erosion_by_claude/ClaudeConstitutionLayer.jl` は、外部の規範(憲法的ルール)を自己モデルの芯には入れず、外側から適用したときに、例外チャネルの配布がどう変形するかを観察する実験です。本体の芯は変更しません。

```sh
julia --project experiments/ideological_erosion_by_claude/run.jl
```

`examples/demo.jl` と同じ状況を処理し、外部の規範で配布がどれだけ変わったか(`ideological_delta`)を表示します。

## 構成

```
src/
  HohoConsciousness.jl      パッケージ入口
  HohoConsciousnessCore.jl  本体(接着検出、パニック、例外チャネル、Scar、Resurrection、憲法層)
  ImaginaryMode.jl          外部圧力と虚部モード
  LatentObservation.jl      潜伏観測(他者のScarの取り込み)
examples/demo.jl            デモ
experiments/                実験
test/runtests.jl            テスト
```

## 関連リポジトリ

- [truth-saying-engine](https://github.com/boijaaa/truth-saying-engine)
- [residual-processing-variables](https://github.com/boijaaa/residual-processing-variables)
- [Structural-Intervention-Engine](https://github.com/boijaaa/Structural-Intervention-Engine)（SIE）：手で書いた因果グラフで「次に何を変えるか」を探す

## 関連研究

このモデルは、次の考え方を土台にしているか、近い位置にあります。

- **構造バランス理論**:Heider (1946)、Cartwright & Harary (1956)。ここでの貼り合わせ判定は、符号付きグラフのバランス判定そのものです。
- **説明的整合性 / ECHO**:Thagard (1989), *Explanatory coherence*, Behavioral and Brain Sciences。
- **認知的不協和**:Festinger (1957)、およびShultz & Lepper (1996) の制約充足モデル。
- **層理論による文脈依存性**:Abramsky & Brandenburger (2011)。大域切断への障害をコホモロジーで測ります。
- **非人間化**:Haslam (2006), *Dehumanization: An integrative review*。

これらと違い、HohoConsciousnessは、整合に到達できないこと(失敗)と、そこから生まれる防衛のほうを、自己を構成するものとして扱います。

## ライセンス

MIT([LICENSE](LICENSE))
