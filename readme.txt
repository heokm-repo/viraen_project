Viraen (바랜) – 중고거래 & 커뮤니티 플랫폼 개발 명세서 (Phase 2)

1. 기본 정보
항목	내용
앱 이름	Viraen (바랜)
의미	‘빛이 바랜 물건들’ — 시간이 지나도 가치를 지닌 물건들을 다시 연결
앱 종류	지역 기반 중고 거래 및 모임 커뮤니티 앱
플랫폼	Android / iOS (App) + Web (Admin)
목표 버전	Phase 2 (서비스 고도화 및 커뮤니티 확장)

2. 핵심 기능 요약
구분	기능명	설명
Auth	Google 로그인	Supabase Auth 기반 소셜 로그인
지역 인증	동네 인증	GPS 기반 위치 인증 (네이버 지도 API), 최대 2개 동네 등록
홈 화면	상품 목록	거리순/최신순 정렬, 키워드 검색 및 필터링, 글쓰기(FAB)
상품 등록	사진, 제목, 가격, 설명	이미지 업로드 (Supabase Storage) + DB 저장, 자동 카테고리 분류
상품 상세	상세 정보	판매자 정보, 찜하기, 신고하기, 채팅 연결
채팅 기능	1:1 실시간 채팅	낙관적 UI, 푸시 알림(FCM), 채팅방 리스트 그룹화
안전/운영	신고 및 제재	게시글/채팅/유저 신고, 관리자 제재 시스템 (경고/정지/영구정지)
자동 검열	AI 기반 검열	이미지/텍스트 자동 검열 (Hive API), 유해 콘텐츠 자동 신고
모임(예정)	소모임 커뮤니티	모임 개설/가입, 게시판, 그룹 채팅 (화면만 구현됨)
관리자(Web)	통합 관리 시스템	대시보드, 신고 처리, 유저 제재, 상품 관리
마이페이지	프로필/내역 관리	프로필 수정, 판매 내역, 회원 탈퇴 (30일 복구 가능)

3. 기술 스택
영역	기술	설명
Frontend (App)	Flutter	Android/iOS 크로스 플랫폼
Frontend (Web)	Flutter Web	관리자 페이지 (반응형)
Backend / DB	Supabase	PostgreSQL, Auth, Storage, Edge Functions
Auth	Supabase Auth	Google OAuth
Push 알림	FCM / Edge Functions	채팅 및 알림 발송
Search	Supabase DB Search	Text Search (tsvector)
위치 서비스	네이버 지도 API	GPS 좌표 → 행정동 주소 변환
이미지 분석	Google ML Kit	상품 카테고리 자동 분류
AI 검열	Hive API	이미지/텍스트 유해 콘텐츠 자동 감지

4. 데이터베이스 구조 (Supabase PostgreSQL)

[기본 테이블]
- **users** (사용자 정보)
  - id: UUID (PK), email, nickname, google_name, profile_image
  - role: TEXT ('USER', 'ADMIN', 'SYSTEM')
  - status: TEXT ('ACTIVE', 'WITHDRAWN', 'BANNED', 'SUSPENDED')
  - active_region_id: TEXT (현재 활성 동네), banned_until: TIMESTAMPTZ
  - fcm_token: TEXT, created_at, updated_at

- **products** (상품 정보)
  - id: BIGINT (PK), title, description, price, images[], seller_id
  - status: TEXT ('SALE', 'RESERVED', 'SOLD', 'HIDDEN', 'DELETED', 'BANNED')
  - region_id: TEXT (등록 동네), category: TEXT, trade_location, trade_time
  - is_price_negotiable, is_location_negotiable, original_image_urls (제재 시 백업)
  - created_at, updated_at

- **chats** (채팅방)
  - id: BIGINT (PK), product_id, buyer_id, seller_id, created_at

- **messages** (메시지)
  - id: BIGINT (PK), chat_id, sender_id, text, is_read, created_at

- **regions** (지역 정보)
  - region_id: TEXT (PK, 행정동 코드), si_do, si_gun_gu, eup_myeon_dong
  - full_name: TEXT, location: GEOGRAPHY (PostGIS)

- **user_regions** (유저 지역 인증)
  - id: BIGINT (PK), user_id, region_id, auth_date, created_at
  - (유저당 최대 2개 동네 등록 가능)

[Phase 2 추가 테이블 - 안전/운영]
- **reports** (신고)
  - id: BIGINT (PK), reporter_id: UUID
  - target_type: SMALLINT (0=유저, 1=상품, 2=채팅)
  - target_id: TEXT, reason, description, admin_comment
  - status: TEXT ('PENDING', 'RESOLVED', 'REJECTED', 'COMPLETED')
  - created_at, updated_at

- **user_sanctions** (유저 제재 기록)
  - id: BIGINT (PK), user_id, type: TEXT ('WARNING', 'SUSPENDED', 'BANNED')
  - reason, expires_at (정지 만료일), related_report_id, processed_by
  - created_at

- **user_withdrawals** (유저 탈퇴 기록)
  - user_id: UUID (PK), withdrawn_at, delete_scheduled_at (30일 후 영구 삭제)

- **user_archives** (유저 아카이브)
  - id: UUID (PK), original_user_id, email, google_name, nickname
  - withdrawal_reason, archived_at, preserved_until

- **image_moderation_queue** (이미지 검열 대기열)
  - id: BIGINT (PK), target_table, target_id, image_url
  - status: TEXT ('PENDING', 'SAFE', 'FLAGGED'), hive_result: JSONB
  - created_at

- **text_moderation_queue** (텍스트 검열 대기열)
  - id: BIGINT (PK), target_table, target_id, text_type, text_content
  - status: TEXT ('PENDING', 'SAFE', 'FLAGGED'), hive_result: JSONB
  - created_at
  - text_type: TEXT ('message', 'product_title', 'product_description', 'user_nickname')

[Phase 2 예정 테이블 - 모임]
- **clubs** (모임) - 미구현
- **club_members** (모임 멤버) - 미구현
- **club_posts** (모임 게시글) - 미구현

5. UI 흐름도 (Phase 2)
[앱 실행]
 ↓
① 로그인/회원가입 (Google OAuth)
 ↓
② 유저 상태 확인
 ┣ WITHDRAWN → 탈퇴 복구 다이얼로그
 ┣ BANNED → 로그아웃 및 에러 메시지
 ┣ ACTIVE → 동네 인증 여부 확인
 ┃    ┣ 동네 없음 → 동네 인증 화면 (GPS + 약관 동의)
 ┃    ┗ 동네 있음 → 메인 화면
 ↓
③ 메인 탭 (Bottom Navigation) - *4탭 구조*
 ┣ 🏠 홈: 상품 목록 + 검색/필터 (거리순/최신순/가격순)
 ┃    ┗ (↘ FAB 버튼): 중고거래 글쓰기 화면으로 이동
 ┃
 ┣ 💬 채팅: 1:1 채팅방 리스트 (상품별 그룹화)
 ┃
 ┣ 👥 모임: 모임 화면 (현재 미구현, 화면만 존재)
 ┃
 ┗ 👤 내정보: 프로필 수정, 내 상품 목록, 회원 탈퇴

6. Phase 2 구현 현황

[완료된 기능]
✅ UX 강화: 검색 기능, 로딩/에러 처리, Empty State 구현
✅ 지역 인증: GPS 기반 동네 인증, 최대 2개 동네 등록
✅ 안전 기능: 신고하기, 관리자 제재 시스템 (경고/정지/영구정지)
✅ 자동 검열: 이미지/텍스트 AI 검열 (Hive API), 유해 콘텐츠 자동 신고
✅ 회원 관리: 회원 탈퇴 (30일 복구 가능), 유저 아카이브
✅ 관리자 웹: 대시보드, 신고 처리, 유저 제재 시스템, 상품 관리
✅ 상품 기능: 카테고리 자동 분류 (ML Kit), 지역별 필터링

[예정/미구현 기능]
⏳ 모임 기능: 모임 개설/가입, 게시판, 그룹 채팅 (화면만 구현됨)
⏳ 사용자 차단 기능: 개인 차단 기능 (현재 제재 시스템만 존재)