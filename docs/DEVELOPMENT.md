# ChatGPT Apps — 開発引き継ぎ
更新: 2026-12-25 / Manager V0.5.0

## 構成
- admin/index.html: 統括管理者専用管理画面。GitHub Pages。
- shared/supabase.js: 共通クライアント。公開用キーのみ。セッション永続保存なし。
- supabase-test/index.html: 独立した接続・権限検証ページ V1.0.3。
- chroecho/index.html: クロエコ戦闘研究室。DB統合は未着手。
- supabase/functions/admin-users/index.ts: ダッシュボードから取得した稼働中のソースを整形して保存。保存だけではデプロイされない。
- SQLスキーマ・RPC・RLS・Storageポリシーの完全なバックアップは未取得。推測で再作成しない。

## DBと権限
public: apps, profiles, app_members, app_data, user_data, shared_data。6表でRLS有効を確認済み。
アプリ所属はアカウント作成と別管理。member/admin のアプリ内権限と統括管理者権限は別。
管理APIはBearer認証、getUser、admin_checkを経由してサーバー側の管理クライアントを使用。
秘密鍵・パスワード・アクセストークン・個人データのバックアップを公開リポジトリに入れない。

## 管理API契約
POST admin-users / success:true が成功。
- check
- create: email, display_name, password (12文字以上)
- ban / unban: user_id
- password: user_id, password (12文字以上)
- delete: user_id, confirm (同じuser_id)
サーバーは自身と固定保護IDへの操作を拒否。削除のテスト用メール限定は現状UIのみであり、サーバー側には未実装。
利用停止は長期間ban。既存JWTの即時無効化は未確認。
状態表示は画面内の操作結果のみで、再読み込み後に永続状態を取得しない。

## テスト結果（ユーザー報告・画面・SQL検証）
- 統括管理者ログイン・管理API認証: 成功
- 一般ユーザーの管理画面ログイン拒否: 成功
- アカウント作成、所属付与、権限変更、所属解除: 成功
- user_data: 自分の非公開データCRUD成功、他人の非公開データCRUD拒否（SQLトランザクションによる検証）
- test-user2: 停止操作成功、User is banned により新規ログイン拒否
- test-user2: 再開後のログイン成功
- test-user2: パスワード再設定後の新パスワード認証成功（旧パスワード拒否未確認）
- test-user2: 削除操作成功、削除後ログイン拒否（ユーザー報告）
- test-user は今後の検証用に残す。

## 次の作業
1. SQLスキーマ、RPC、RLS、Storage設定の現状を読み取り専用で取得し、秘密情報を除外して保存。
2. 既存セッションの停止後アクセス、削除時の関連データ・画像の扱いを検証。
3. アプリ間分離、公開・非公開・共有データ、管理API直接呼び出しの権限を検証。
4. 削除制限をサーバー側にも実装。全統括管理者の保護と状態取得APIを検討。
5. 旧パスワード拒否を確認。
6. クロエコのDB統合に進む。

## 再開手順
新しいチャットではこの文書と対象の現行ソースを最初に読む。GitHubの最新コミットを確認してから変更する。Supabaseの稼働設定は別途確認し、GitHub保存だけで反映されたとみなさない。既に合格したテストは変更の影響がある場合に再実行する。未検証項目を合格扱いしない。変更後はこの文書も更新する。

## 2026-12-25 設定収集完了（追記：上記の未取得記述を更新）
13 CSVの原本を受領し、件数を確認。GitHubの参照用スナップショット13ファイルの存在を確認。
保存先: supabase/snapshots/2026-12-25/
- rls-policies.sql (af540e013e8dfce642bd32f3ee0306ed38dde388)
- table-columns.sql (d734740f9a0c10fa682cd6c20a708a2d70222dbd)
- constraints.sql (a6400926988a817d081ba00411466c6192309a71)
- functions.sql (b263c519297625d1de786f44d88d70348a39bcb6)
- private-table-columns.sql (8beae3ff97ae5ded9a009e30f44f41aa10245693)
- private-constraints.sql (757cc2f858d59fd43d34360ac98fd6665e6c7fec)
- triggers.sql (e58c201dc88d2d0f79a66b270ae2abce96efde89)
- indexes.sql (4d3e4508568b5a00d9394a7faf010dad83ef6fdc)
- table-grants.sql (610e2c07b0dad19c0ff2b19ae1594055f6fcdbee)
- function-schema-acl.csv (74f1b8146fbe070c984c3489915137b593d8e7c7)
- rls-status.csv (daf4f8a1b6a0a7134e42147611f02b55efaeea69)
- event-triggers.csv (aba122dd7fe7d051ec738f4b1edc2779b9e7ffb3)
- storage-buckets.csv (f9ffe548e36fecf694fa353e1edce68c94f6d907)
原本件数: RLS 26、public列44、public制約17、関数10、private列7、private制約3、トリガー11、インデックス12、テーブル権限100、関数・スキーマACL12、RLS状態18、イベントトリガー7、バケット3。
SQLへの変換は完全一致の機械照合未完了。復元用マイグレーションとして実行禁止。実データ、画像、Auth設定、デフォルト権限、カラム権限、秘密情報は含まない。復元試験未実施。
次のセキュリティ確認: 既存JWTの停止後アクセス、アプリ間分離、共有データの非公開の意味（現状authenticated全員にSELECT許可）、削除連動、API直接呼び出し。実運用の変更はテスト結果と仕様確認後に行う。

## 管理アプリ V1.0.0 (2026-12-25)
ユーザーがRC版の簡易動作確認で問題なしと報告。正式版へ更新。DB変更なし。shared_data の非公開は登録ユーザー限定閲覧とユーザーが承認。管理API自動確認、共通データ登録、ユーザー検索、所属解除UIを追加。追加機能の個別CRUD試験、既存JWT即時停止、削除連動、完全復元、アプリ間分離とAPI直接アクセスの追加実機試験は未実施。削除は指定テストアカウント限定、停止状態は直近操作のみ表示。次はクロエコのDB連携。SQLスナップショットは復元用として未検証。
