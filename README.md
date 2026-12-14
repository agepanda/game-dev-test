# ゲームリポジトリ雛形

このディレクトリの中身（隠しファイルと `.github/` を含む）を、公開する `game-template` リポジトリのルートに置く。公開後、GitHub リポジトリの Settings で **Template repository** を有効にする。

- `generated/`: Godot 4.8 のプロジェクト。
- `asset_sources/`: Godot に取り込む前の編集用ファイル。
- `production/`: 制作の方針。素材・フォント等のクレジットは [CREDITS.md](./CREDITS.md) に記録する。
- `.github/issue-state-labels.json`: ゲーム作成時に適用する状態ラベルの定義。テンプレート設定だけではラベルやブランチ保護は適用されない。

GitHub Actions の `Godot headless` ジョブは、push と PR で固定版の Godot を使ってプロジェクトのインポートとシーンのロードを確認する。検査はネットワークを無効にしたコンテナで行う。このジョブをブランチ保護の必須チェックに指定する。

Godot を更新する場合は、人間の指示に基づき `generated/project.godot` と `.github/workflows/godot.yml` の固定版を合わせて変更し、公式リリースの `SHA512-SUMS.txt` に記載された Linux x86_64 配布物のハッシュに更新する。
