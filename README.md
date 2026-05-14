# zingg-practice

名寄せライブラリの [Zingg](https://github.com/zinggAI/zingg) を素振りする練習リポジトリ。

`data/raw/*.jsonl` を入力に、Zingg の 4 フェーズ（findTrainingData → label → train → match）を Docker で回す構成。

## 構成

```
.
├── config/
│   └── config.json         # Zingg の設定（fieldDefinition / data / output / modelId 等）
├── data/
│   ├── raw/                # 入力 JSONL を置く（Spark の format=json が JSON Lines を読む）
│   │   └── customers.jsonl # サンプル入力（重複あり 20 件）
│   └── output/             # match フェーズの出力先
├── models/                 # 学習済みモデル & ラベル済みペアの保存先
├── docker-compose.yml      # zinggai/zingg イメージで起動
└── Makefile                # 各フェーズのラッパー
```

## 前提

- Docker / Docker Compose が利用可能なこと
- 初回のみ: `make pull` で `zinggai/zingg:0.4.0` を取得

## 使い方

```bash
# 1. 候補ペアを生成（unlabelled なペアが models/customers/trainingData/unmarked/ に出る）
make find

# 2. 候補ペアを対話的にラベリング（Match / Not a Match / Can't say を入力）
make label

# 3. ラベル済みペアでモデルを学習
make train

# 4. 学習したモデルで全件マッチング → data/output/ に JSON で出力
make match
```

おすすめは `find → label` を数ラウンド回して 30〜40 件くらいラベルを溜めてから `train → match` する流れ。

ワンショットなら `make trainMatch`（train + match を連続実行）。

クリーンアップ:

```bash
make clean-output   # data/output/ だけ消す
make clean          # data/output/ と models/customers/ を消す
make clean-all      # models/ も data/output/ も全消し
```

## 入力データを差し替える

1. `data/raw/` の JSONL を入れ替え（複数ファイルでも OK、ディレクトリ単位で読む）
2. スキーマが変わるなら `config/config.json` を更新:
   - `data[0].schema` … 入力ファイルのスキーマ（Spark DDL 形式）
   - `fieldDefinition` … 比較対象のフィールドと matchType（`FUZZY` / `EXACT` / `EMAIL` / `DONT_USE` 等）

## 注意点

- `modelId` を変えると別モデル扱いになるので、ラベルをやり直したい時は `models/<modelId>/` を消すか `modelId` を変える
- `label` フェーズは対話入力が必要なので、`make label` を素の docker compose run（`-it` 付き）で実行している
- Spark の `format=json` は **JSON Lines（1 行 1 JSON）** がデフォルト。改行入り JSON を扱いたいときは `multiLine` オプションが必要

## マネージドサービスとの比較（AWS Entity Resolution）

セルフホストの Zingg と同じ「名寄せ／エンティティ解決」を、AWS の [AWS Entity Resolution](https://aws.amazon.com/jp/entity-resolution/) でフルマネージドに済ませる選択肢もある。本リポジトリで素振りした感覚を本番に持っていく際の比較メモ。

| 観点               | Zingg（このリポジトリ）                              | AWS Entity Resolution                                                 |
| ------------------ | ----------------------------------------------------- | --------------------------------------------------------------------- |
| 形態               | OSS（Apache-2.0）／Spark ジョブとして自走             | AWS フルマネージド（インフラ・モデル管理不要）                          |
| マッチング手法     | アクティブラーニング（ラベル付け → 学習 → マッチ）    | ルールベース／ML ベース（マネージド）／プロバイダ提供のデータベース  |
| 入力               | 任意の Spark データソース（JSON/CSV/Parquet/JDBC 等）  | S3（CSV）／AWS Glue カタログ／Lake Formation                          |
| 出力               | 任意の Spark シンク                                   | S3／Glue 経由でデータレイクへ                                          |
| 学習データ         | ユーザーが対話的にラベル付け（数十件〜）              | ML マッチングはラベル不要（教師なし）。ルール／プロバイダ方式もあり    |
| ランニングコスト   | 自前の Spark クラスタ／ローカル実行のみ              | 処理レコード数に応じた従量課金                                         |
| 運用負荷           | クラスタ・モデル・スケジューラを自分で面倒見る         | AWS 側がスケール／可用性を担保                                         |
| ベンダーロックイン | なし                                                  | 強い（AWS 前提）                                                       |
| 強み               | カスタマイズ性、コスト、オンプレ可、ラベルを通じて精度を追い込める | 立ち上げの速さ、運用ゼロ、Glue/Lake Formation との統合、3rd-party データ提供との連携 |

ざっくり使い分けの目安:

- **Zingg が向くケース**: 学習データを作り込んで精度をチューニングしたい／オンプレ／コスト最重視／既存の Spark 基盤に乗せたい
- **AWS Entity Resolution が向くケース**: AWS 上にデータがある／学習データを作る工数を取りたくない／運用したくない／プロバイダのリファレンスデータ（住所・企業情報など）と突き合わせたい

このリポジトリで Zingg の挙動を一度体験しておくと、Entity Resolution の「ML マッチングワークフロー」「ルールベースマッチングワークフロー」「プロバイダサービスベースマッチングワークフロー」のどれを選ぶかの判断もしやすくなる。
