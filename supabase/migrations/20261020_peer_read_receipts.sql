-- Return the other participant's read timestamp only to members of the room.
-- This avoids exposing participant rows directly through the client.
create or replace function public.get_peer_last_read_at(p_conversation_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = public
as $$
  select peer.last_read_at
  from public.conversation_participants as peer
  where peer.conversation_id = p_conversation_id
    and peer.user_id <> auth.uid()
    and exists (
      select 1
      from public.conversation_participants as member
      where member.conversation_id = p_conversation_id
        and member.user_id = auth.uid()
    )
  limit 1;
$$;

revoke all on function public.get_peer_last_read_at(uuid) from public;
grant execute on function public.get_peer_last_read_at(uuid) to authenticated;
