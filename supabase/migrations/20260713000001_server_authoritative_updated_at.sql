-- updated_at을 서버 시각으로 통일 (INSERT 포함)
--
-- 문제: 기존 moddatetime 트리거는 UPDATE에만 동작해서, 새 행(INSERT)은
-- 클라이언트 시계로 찍은 updated_at이 그대로 저장됨. 기기 간 시계 차이가 있으면
-- 다른 기기의 pull 커서(updated_at > :cursor)보다 과거 값이 되어 영원히 동기화되지 않음.
-- (증상: 시계가 빠른 기기 → 느린 기기 방향만 동기화되고 반대는 누락)
--
-- 해결: INSERT/UPDATE 모두 서버 now()로 updated_at을 세팅. 커서 비교가 항상
-- 단조 증가하는 서버 시각 기준이 되어 누락이 발생하지 않음.

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- 기존 UPDATE 전용 moddatetime 트리거 제거 후 INSERT/UPDATE 통합 트리거로 교체
drop trigger if exists locations_set_updated_at on public.locations;
drop trigger if exists containers_set_updated_at on public.containers;
drop trigger if exists items_set_updated_at on public.items;

create trigger locations_set_updated_at before insert or update on public.locations
  for each row execute procedure public.set_updated_at();
create trigger containers_set_updated_at before insert or update on public.containers
  for each row execute procedure public.set_updated_at();
create trigger items_set_updated_at before insert or update on public.items
  for each row execute procedure public.set_updated_at();
