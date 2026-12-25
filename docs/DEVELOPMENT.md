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
