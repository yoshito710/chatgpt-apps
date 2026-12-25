import {createClient} from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';
export const supabase=createClient('https://lpmafpgzugawvtrevwxq.supabase.co','sb_publishable_BYkiAdOmb59kKknQrTt6Tg_c7qmVdoB',{auth:{persistSession:false,autoRefreshToken:true,detectSessionInUrl:false}});
export function unwrap(r){if(r.error)throw r.error;return r.data;}
export async function login(email,password){return unwrap(await supabase.auth.signInWithPassword({email:email.trim(),password}));}
export async function logout(){return unwrap(await supabase.auth.signOut({scope:'local'}));}
export async function rpc(name,args={}){return unwrap(await supabase.rpc(name,args));}
export async function appBySlug(slug){return unwrap(await supabase.from('apps').select('*').eq('slug',slug).single());}
export async function setAssetVisibility(bucket,path,isPublic){return rpc('set_asset_visibility',{target_bucket:bucket,target_name:path,make_public:isPublic});}
