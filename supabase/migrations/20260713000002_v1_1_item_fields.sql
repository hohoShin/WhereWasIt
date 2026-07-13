-- v1.1 신규 필드 추가: 유통기한/보증기한 알림 + 바코드 스캔
--
-- expires_at/warranty_expires_at는 timestamptz로 저장하지만 앱 레이어에서
-- 기기 로컬 캘린더 자정으로 정규화한 날짜만 넣는다(Date+Korean.startOfDayLocal).
-- 기존 set_updated_at 트리거는 insert/update 전체를 커버하므로 트리거 변경 불필요.

alter table public.items
  add column expires_at timestamptz,
  add column warranty_expires_at timestamptz,
  add column barcode text;
