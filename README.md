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
