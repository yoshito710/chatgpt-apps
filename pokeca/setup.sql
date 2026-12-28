-- Run once in the existing Supabase SQL Editor. No existing app tables are modified.
create table if not exists public.pk_rooms (
 code text primary key, seats uuid[] not null, names text[] not null,
 game jsonb not null default '{"phase":"lobby","players":[null,null],"turn":0,"round":1,"log":[],"chat":[]}'::jsonb,
 rev bigint not null default 0, updated_at timestamptz not null default now()
);
create table if not exists public.pk_decks (
 id uuid primary key default gen_random_uuid(), owner uuid not null default auth.uid(),
 name text not null, cards jsonb not null, updated_at timestamptz not null default now()
);
alter table public.pk_rooms enable row level security;
alter table public.pk_decks enable row level security;
revoke all on public.pk_rooms from anon, authenticated;
grant select,insert,update,delete on public.pk_decks to authenticated;
drop policy if exists pk_deck_owner on public.pk_decks;
create policy pk_deck_owner on public.pk_decks for all to authenticated using(owner=auth.uid()) with check(owner=auth.uid());
create or replace function public.pk_room(p_code text,p_action text,p_data jsonb default '{}'::jsonb,p_rev bigint default -1)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public as $$
declare u uuid:=auth.uid(); r public.pk_rooms%rowtype; i int; j int; g jsonb; q jsonb; v jsonb; a jsonb; b jsonb; nm text; other int; z text; c text; tmp uuid; tn text;
begin
 if u is null then raise exception 'Login required'; end if;
 c:=upper(trim(p_code)); if c !~ '^[A-Z0-9]{8}$' then raise exception 'Invalid room code'; end if;
 if p_action='create' then
 insert into public.pk_rooms(code,seats,names) values(c,array[u,null::uuid,null::uuid],array[left(coalesce(p_data->>'name','Player 1'),30),'','']);
 end if;
 select * into r from public.pk_rooms where code=c for update;
 if not found then raise exception 'Room not found'; end if;
 i:=array_position(r.seats,u);
 if i is null and p_action='join' then
   for j in 1..3 loop
    if r.seats[j] is null and (j=3 or r.game->>'phase'='lobby') then i:=j;exit;end if;
   end loop;
   if i is null then raise exception 'Room full';end if;
   r.seats[i]:=u;r.names[i]:=left(coalesce(p_data->>'name','Guest'),30);
   update public.pk_rooms set seats=r.seats,names=r.names,rev=rev+1,updated_at=now() where code=c returning * into r;
 end if;
 if i is null then raise exception 'Not a member'; end if;
 g:=r.game; other:=3-i;
 if p_action not in ('get','create','join') then
   if p_rev<>r.rev then raise exception 'Board changed; refresh and retry';end if;
   if p_action='chat' then
      g:=jsonb_set(g,'{chat}',coalesce(g->'chat','[]'::jsonb)||jsonb_build_array(jsonb_build_object('who',r.names[i],'text',left(p_data->>'text',300))));
      if jsonb_array_length(g->'chat')>80 then g:=jsonb_set(g,'{chat}',(g->'chat')-0);end if;
   elsif p_action='leave' then
      if i<3 and g->>'phase'='playing' then raise exception 'End match before leaving';end if;
      r.seats[i]:=null;r.names[i]:='';
      if i<3 then g:=jsonb_set(g,array['players',(i-1)::text],'null'::jsonb);end if;
   elsif p_action='swap' then
      j:=(p_data->>'seat')::int;
      if g->>'phase' not in ('lobby','finished') or i<>3 or j not in (1,2) or r.seats[j] is null then raise exception 'Cannot swap';end if;
      tmp:=r.seats[j];r.seats[j]:=r.seats[i];r.seats[i]:=tmp;tn:=r.names[j];r.names[j]:=r.names[i];r.names[i]:=tn;i:=j;
      g:=jsonb_build_object('phase','lobby','players',jsonb_build_array(null,null),'turn',0,'round',1,'log','[]'::jsonb,'chat',g->'chat');
   elsif i=3 then raise exception 'Spectators cannot modify the match';
   elsif p_action='ready' then
      if g->>'phase'<>'lobby' then raise exception 'Not in lobby';end if;
      q:=p_data->'player';
      if jsonb_typeof(q->'deck')<>'array' or jsonb_array_length(q->'deck')<>60 then raise exception '60 cards required';end if;
      if (select count(distinct x->>'id') from jsonb_array_elements(q->'deck') x)<>60 then raise exception 'Duplicate IDs';end if;
      if length(q::text)>4000000 then raise exception 'Deck images too large';end if;
      g:=jsonb_set(g,array['players',(i-1)::text],q);
   elsif p_action='start' then
      if g->>'phase'<>'lobby' or g#>'{players,0}'='null'::jsonb or g#>'{players,1}'='null'::jsonb then raise exception 'Both players must be ready';end if;
      g:=jsonb_set(g,'{phase}','"playing"');g:=jsonb_set(g,'{turn}',to_jsonb((random()<0.5)::int));
   elsif p_action='board' then
      if g->>'phase'<>'playing' then raise exception 'Not playing';end if;
      q:=p_data->'player'; a:=g#>array['players',(i-1)::text];
      -- Every card must retain its ID and image reference. Clients cannot change the opponent.
      select jsonb_agg(x order by x->>'id') into v from jsonb_array_elements(a->'cards') x;
      if q->'cards' is distinct from a->'cards' then raise exception 'Card inventory cannot change';end if;
      if q->'images' is distinct from a->'images' then raise exception 'Card images cannot change';end if;
      select jsonb_agg(id order by id) into a from (
        select x->>'id' id from jsonb_each(q->'zones') e cross join lateral jsonb_array_elements(e.value) x
      ) s;
      select jsonb_agg(x->>'id' order by x->>'id') into b from jsonb_array_elements(q->'cards') x;
      if exists(select 1 from jsonb_each(q->'zones') e cross join lateral jsonb_array_elements(e.value) x where not exists(select 1 from jsonb_array_elements(q->'cards') y where y->>'id'=x->>'id' and y->>'img'=x->>'img')) then raise exception 'Card image reference mismatch';end if;
      if a is distinct from b or jsonb_array_length(b)<>60 then raise exception 'Card inventory mismatch';end if;
      g:=jsonb_set(g,array['players',(i-1)::text],q);
      g:=jsonb_set(g,'{log}',coalesce(g->'log','[]'::jsonb)||jsonb_build_array(r.names[i]||'：'||left(coalesce(p_data->>'log','盤面操作'),120)));
   elsif p_action='endturn' then
      if g->>'phase'<>'playing' or (g->>'turn')::int<>i-1 then raise exception 'Not your turn';end if;
      g:=jsonb_set(g,'{turn}',to_jsonb(other-1));g:=jsonb_set(g,'{round}',to_jsonb((g->>'round')::int+1));
   elsif p_action='finish' then
      if g->>'phase'<>'playing' then raise exception 'Not playing';end if;
      g:=jsonb_set(g,'{phase}','"finished"');g:=jsonb_set(g,'{winner}',to_jsonb(other-1));
   elsif p_action='reset' then
      if g->>'phase'<>'finished' then raise exception 'Finish match first';end if;
      g:=jsonb_build_object('phase','lobby','players',jsonb_build_array(null,null),'turn',0,'round',1,'log','[]'::jsonb,'chat',g->'chat');
   else raise exception 'Unknown action';end if;
   if jsonb_array_length(g->'log')>150 then g:=jsonb_set(g,'{log}',(g->'log')-0);end if;
   update public.pk_rooms set game=g,seats=r.seats,names=r.names,rev=rev+1,updated_at=now() where code=c returning * into r;
 end if;
 g:=r.game;
 -- Project only visible information. Never return opposing hidden identities or unused images.
 if i in (1,2) then
   j:=3-i-1;
   q:=g#>array['players',j::text];
   if q is not null and q<>'null'::jsonb then
      v:='{}'::jsonb;
      for z in select jsonb_object_keys(q->'zones') loop
        if z in ('deck','hand','prize','temp') then
          select coalesce(jsonb_agg(case when coalesce((x->>'reveal')::boolean,false) then x else jsonb_build_object('hidden',true) end),'[]'::jsonb) into a from jsonb_array_elements(q->'zones'->z) x;
          v:=jsonb_set(v,array[z],a,true);
        else
          v:=jsonb_set(v,array[z],coalesce(q->'zones'->z,'[]'::jsonb),true);
        end if;
      end loop;
      select coalesce(jsonb_object_agg(k,q->'images'->k),'{}'::jsonb) into a from (
       select distinct x->>'img' k from jsonb_each(v) e cross join lateral jsonb_array_elements(e.value) x where x ? 'img'
      ) s;
      q:=jsonb_build_object('zones',v,'images',a,'bench',q->'bench','markers',q->'markers');
      g:=jsonb_set(g,array['players',j::text],q);
   end if;
 end if;
 return jsonb_build_object('code',c,'seat',i-1,'names',to_jsonb(r.names),'rev',r.rev,'game',g);
end $$;
revoke all on function public.pk_room(text,text,jsonb,bigint) from public, anon;
grant execute on function public.pk_room(text,text,jsonb,bigint) to authenticated;
