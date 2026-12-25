import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://yoshito710.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function response(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: corsHeaders });
  if (req.method !== "POST") return response({ error: "Method not allowed" }, 405);
  try {
    const url = Deno.env.get("SUPABASE_URL")!;
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const authorization = req.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) return response({ error: "ログインが必要です" }, 401);
    const client = createClient(url, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const token = authorization.slice(7);
    const { data: { user }, error: authError } = await client.auth.getUser(token);
    if (authError || !user) return response({ error: "認証に失敗しました" }, 401);
    const { data: isAdmin, error: adminError } = await client.rpc("admin_check");
    if (adminError || isAdmin !== true) return response({ error: "管理者権限がありません" }, 403);
    const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const body = await req.json();
    const action = body.action;
    const protectedUser = "2bb718cc-3b11-4ebc-ae82-1ea955b0a833";
    if (action === "check") return response({ success: true });
    if (action === "create") {
      const email = String(body.email || "").trim();
      const password = String(body.password || "");
      const name = String(body.display_name || "").trim();
      if (!email || password.length < 12 || !name) return response({ error: "名前・メール・12文字以上のパスワードが必要です" }, 400);
      const { data, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true, user_metadata: { display_name: name } });
      if (error) throw error;
      const { error: profileError } = await admin.from("profiles").upsert({ id: data.user.id, display_name: name });
      if (profileError) {
        const rollback = await admin.auth.admin.deleteUser(data.user.id);
        if (rollback.error) return response({ error: "プロフィール登録と作成取消に失敗しました。管理画面を確認してください" }, 500);
        throw profileError;
      }
      return response({ success: true, user_id: data.user.id });
    }
    const userId = String(body.user_id || "");
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(userId)) return response({ error: "ユーザーIDが不正です" }, 400);
    if (userId.toLowerCase() === protectedUser || userId.toLowerCase() === user.id.toLowerCase()) return response({ error: "統括管理者自身への操作は禁止されています" }, 403);
    if (action === "ban" || action === "unban") {
      const { error } = await admin.auth.admin.updateUserById(userId, { ban_duration: action === "ban" ? "876000h" : "none" });
      if (error) throw error;
      return response({ success: true });
    }
    if (action === "password") {
      const password = String(body.password || "");
      if (password.length < 12) return response({ error: "パスワードは12文字以上にしてください" }, 400);
      const { error } = await admin.auth.admin.updateUserById(userId, { password });
      if (error) throw error;
      return response({ success: true });
    }
    if (action === "delete") {
      if (body.confirm !== userId) return response({ error: "削除確認が必要です" }, 400);
      const { error } = await admin.auth.admin.deleteUser(userId);
      if (error) throw error;
      return response({ success: true });
    }
    return response({ error: "未対応の操作です" }, 400);
  } catch (err) {
    console.error("admin-users error:", JSON.stringify(err, ["name", "message", "code", "status", "details", "hint"]));
    return response({ error: "管理操作に失敗しました" }, 500);
  }
});
