# Pokit 전체 API 명세서

기준은 현재 FastAPI 코드, Figma 완성본, 기존 DB 설계다. **구현**은 코드 확인, **예정**은 제안 계약, **확장**은 기존 계약에 추가할 항목을 뜻한다. 예정 경로와 필드는 팀 합의 후 확정한다. 상세 화면, 검색, 캘린더의 저장 필드는 운영 DB와 대조한다.

## 프런트엔드 연동 현황

- 개발 서버는 `https://pokit-backend.onrender.com`이다. 기존 공모전 목록·상세는 검색·필터와 포스터 링크까지 배포됐다.
- 이번 브랜치의 신규 API는 로컬 구현 상태다. 운영 Supabase 마이그레이션 적용과 Render 배포 후 프런트엔드에서 연동할 수 있다.
- 신규 구현은 이 명세의 HTTP 메서드, 경로, 인증, 요청 필드, 응답 필드 및 상태 코드를 따른다. 계약 변경이 필요하면 프런트엔드와 먼저 합의하고 명세와 테스트를 함께 갱신한다.

## 공통 계약

- 로컬 주소 `http://127.0.0.1:8000`, Swagger `/docs`, OpenAPI `/openapi.json`.
- 🔒는 `Authorization: Bearer <access_token>` 필요. 서버가 소유자를 토큰에서 결정한다. 쓰기는 `Content-Type: application/json`.
- 날짜는 `YYYY-MM-DD`, 시각은 시간대가 포함된 ISO 8601. 날짜 기반 접수 상태는 한국 시간 기준. 원문에 시각이 없으면 날짜만 표시한다.
- 예정 목록 공통 쿼리는 `limit` 기본 20·최대 100, `offset` 기본 0. `count`는 반환 수, `total`은 페이지 적용 전 결과 수. 기존 목록의 기본 동작과 응답 키는 호환 유지.
- 예정 API에서 없는 리소스·타인 소유 리소스·비공개 공고는 `404`. 인증 실패는 `401`, 요청 검증은 `422`, 상태 충돌은 `409`, 외부 연동 실패는 `502` 또는 일시적 불가 시 `503`. 삭제 성공 `204`는 본문 없음. 오류 본문은 `{"detail":"오류 메시지"}`이며 입력 검증의 `detail`은 배열일 수 있다.

## 서비스·계정·온보딩

| ID | 메서드·경로 | 상태 | 요청 → 성공 응답 |
| --- | --- | --- | --- |
| SYS-01 | GET / | 구현 | 없음 → 200 `{message}` |
| SYS-02 | GET /health | 구현 | 없음 → 200 `{status}` |
| AUTH-01 | GET /auth/me 🔒 | 구현 | 없음 → 200 `{id,email}` |
| SCHOOL-01 | GET /schools | 구현 | `keyword` 필수, 공백 제거 후 최소 2자, 입력 최대 50자 → 200 `{count,schools}` |
| PROFILE-01 | GET /onboarding/options | 로컬 구현·마이그레이션 대기 | 없음 → 200 `{jobs:[{id,name}],experience_levels:[],challenge_activity_types:[{id,name}]}`. 조회 실패 503 |
| PROFILE-02 | GET /profiles/me 🔒 | 로컬 구현 | 없음 → 200 `{profile,challenge_activity_type_ids}`. 프로필 미작성 시 `profile:null` |
| PROFILE-03 | PUT /profiles/me 🔒 | 로컬 구현 | 프로필 전체 입력과 도전 활동 유형 ID 배열 → 200 PROFILE-02와 동일 |

학교 항목은 `school_name, school_code, education_office_code, education_office_name, address, school_type`. 검색 결과가 없으면 빈 배열. NEIS 호출 실패는 502, 키 미설정 503.

온보딩 선택지 API는 인증 없이 호출한다. 두 분류 배열은 ID 오름차순이며, 경험 수준은 `["입문","초급","중급","상급"]`을 반환한다.

신규 API 배포에는 `support_personal_apis` 마이그레이션을 먼저 적용해야 한다. 온보딩 선택지 읽기, 사용자별 접근 제어, 프로필과 선호 활동 유형을 한 트랜잭션으로 저장하는 함수가 포함된다.

프로필 저장 예시

```json
{
  "name": "홍길동",
  "school_name": "미림마이스터고등학교",
  "school_code": "7011569",
  "education_office_code": "B10",
  "grade": 2,
  "class_number": 1,
  "student_number": 3,
  "job_id": 2,
  "experience_level": "초급",
  "challenge_activity_type_ids": [1, 3]
}
```

직무와 활동 유형 ID는 옵션 응답의 값을 사용한다. 유형 목록은 중복 제거 후 프로필과 함께 저장한다. Figma의 관심 분야 복수 선택과 현재 `job_id` 단일 저장은 합의 대기다. 약관 동의 이력은 보존 요구와 버전 정책 합의 후 계약 확정.

| 기능 | 처리 위치 | 입력 → 결과 |
| --- | --- | --- |
| 회원가입·이메일 확인·재발송 | Supabase Auth SDK | 이메일, 비밀번호, 이메일 인증 코드 → 계정·인증 상태. 6자리 OTP 흐름은 설정 검증 필요 |
| 로그인·세션 갱신·로그아웃 | Supabase Auth SDK | 이메일·비밀번호 또는 세션 → 세션·Access Token, 로그아웃 시 세션 종료 |
| 비밀번호 재설정 | Supabase Auth SDK | 이메일, 확인된 복구 세션, 새 비밀번호 → 갱신 결과 |

## 활동 기록

| ID | 메서드·경로 | 상태 | 요청 → 성공 응답 |
| --- | --- | --- | --- |
| ACT-01 | GET /activities/me 🔒 | 로컬 확장 | `q,category,sort,limit,offset` → 200 `{count,activities,total}`. 무인자 호출은 기존 전체 목록 동작 유지 |
| ACT-02 | POST /activities 🔒 | 구현 | 활동 입력 → 201 `{message,activity}`. 저장 결과 빈 배열이면 현재 `activity:null` |
| ACT-03 | GET /activities/{activity_id} 🔒 | 로컬 구현 | UUID → 200 `{activity}` |
| ACT-04 | PATCH /activities/{activity_id} 🔒 | 로컬 구현 | UUID와 변경한 활동 필드 → 200 `{activity}` |
| ACT-05 | DELETE /activities/{activity_id} 🔒 | 로컬 구현 | UUID → 204 |
| ACT-06 | GET /activities/stats 🔒 | 로컬 구현 | `month=YYYY-MM` → 200 `{month,total,by_category:[{category,count}],monthly:[{month,count}]}`. 선택 월 포함 최근 6개월 |

**활동 입력**에는 `category`와 `title`(1~100자)이 필수다. 분류는 프로젝트·수상·자격증·대외활동. `end_date`가 null이면 앱에서 진행 중으로 표시한다. `description`은 최대 3,000자, 기본 빈 문자열. 선택 필드는 `start_date,end_date,role,tech_stack,link,organizer,result,issuer,acquired_date,is_awarded,award_name`. `tech_stack`은 문자열이며 `is_awarded` 기본값은 false. 두 날짜가 있으면 종료일 ≥ 시작일. 수상 시 수상명 필수, 자격증은 수상 불가. 응답 활동에는 `id,user_id,created_at,updated_at`도 포함된다. PATCH는 생략한 필드 유지, nullable 필드에 명시적 null 입력 시 값 삭제.

```json
{"category":"프로젝트","title":"학교 일정 앱","start_date":"2026-11-01","tech_stack":"Flutter, Dart"}
```

현재 등록 API의 DB 제약 위반은 400, 요청 모델 검증 실패는 422, 조회·저장 외부 오류는 502. 통계는 한국 시간 기준 등록 월로 집계하며 수상 여부와 관계없이 활동 한 건을 한 번 센다. 파일 첨부가 필수라면 저장소·권한·활동 연결 계약을 추가로 정의한다.

## 공모전·탐색·북마크

| ID | 메서드·경로 | 상태 | 요청 → 성공 응답 |
| --- | --- | --- | --- |
| CONTEST-01 | GET /contest | 구현 | 제목, 분야, 접수 상태, 마감일 범위, 정렬, 페이지 → 200 `{count,total,contests}`. 기본 50건 |
| CONTEST-02 | GET /contest/{contest_id} | 구현 | UUID → 200 `{contest}`. 미승인·미존재 404, 잘못된 UUID 422, 조회 실패 503 |
| CONTEST-03 | GET /contest/recommendations 🔒 | 로컬 구현 | `limit,offset` → 200 `{count,total,contests}`. 희망 직무, 도전 활동 유형, 개발 경험, 활동 이력, 북마크와 최신 AI 분석 기반 |
| BOOKMARK-01 | GET /bookmarks 🔒 | 로컬 구현 | `limit,offset` → 200 `{count,total,bookmarks:[{contest_id,created_at,contest}]}` |
| BOOKMARK-02 | PUT /bookmarks/{contest_id} 🔒 | 로컬 구현 | UUID → 200 `{contest_id,bookmarked:true}`. 반복 호출 시 한 건 유지 |
| BOOKMARK-03 | DELETE /bookmarks/{contest_id} 🔒 | 로컬 구현 | UUID → 204. 이미 삭제된 경우에도 204 |
| SEARCH-01 | GET /contest/search-trends | 로컬 구현 | `limit` 기본 10·최대 20 → 200 `{keywords:[{keyword}]}`. 한국 시간 최근 7일 집계 |

**목록 카드**는 현재 `id,title,organizer,category,application_deadline,source_url,poster_url,recruitment_status`. 현재 조회 오류는 503. 확장 쿼리는 `q,category,recruitment_status,deadline_from,deadline_to,sort,limit,offset`. 첫 정렬값은 `deadline`과 `newest`, 인기·추천 정렬은 산정 기준 합의 후 추가. 참가 방식 필터는 저장 모델 확정 이후에 연결한다. 공개 목록·상세·추천은 승인 공고를 대상으로 한다. 목록과 상세의 접수 상태는 한국 시간의 날짜 기준으로 계산한다. 오늘 마감은 `closes_today`, 내일부터 3일 이내 마감은 `closing_soon`, 나머지 모집 중은 `open`이다. 접수 예정·마감·일정 미확인은 각각 `upcoming`, `closed`, `unknown`이다. 프런트 목록에서 대상과 활동 유형 필터는 사용하지 않는다.

**상세 응답**은 카드 필드와 `description,target_audience,high_school_eligible,activity_start,activity_end`를 사용한다. 확인 가능한 경우 기존 접수 시작일도 표시할 수 있다. `high_school_eligible:null`은 참가 자격 미확인이다. `poster_url`은 포스터가 없으면 null이다. 상세 조회는 `awards`(시상 내역), `contact`(문의처), `application_method`(접수 방법), `competition_schedule`(대회 일정)을 문자열 또는 null로 반환한다. 여러 줄로 된 값의 줄바꿈은 유지한다. `competition_schedule`은 심사·발표·본선 같은 대회 일정이며 접수 시작일·마감일과 별도다. 참가 방식, 시작·마감 시각, 직접 신청 URL은 저장 방식 합의 대기. `source_url`은 공식 공고를 여는 용도로 쓴다. 상세 API는 위비티 크롤러 수집 필드를 변경하지 않고 구현 가능하다.

공고 공유와 기기 내 최근 검색어 관리는 Flutter에서 처리할 수 있다. 위비티 수집·검토·승인은 사용자 공개 조회와 별도 운영 흐름이다.

## AI 분석·홈

| ID | 메서드·경로 | 상태 | 요청 → 성공 응답 |
| --- | --- | --- | --- |
| AI-01 | GET /analysis/me 🔒 | 로컬 구현 | 없음 → 200 `{analysis}`. 이력 없으면 null |
| AI-02 | POST /analysis 🔒 | 로컬 구현 | 본문 없음 → 200 `{analysis}`. 희망 직무·경험 수준·내 활동을 서버에서 조회 |

분석 응답 필드는 `id,job_id,activity_count,analyzed_at,strengths,weaknesses,feedback,is_stale`. 강점과 보완점은 문자열 배열이다. 활동이 비어 있거나 직무가 미선택이면 409다. 생성은 서버 환경 변수 `OPENAI_API_KEY`와 `OPENAI_MODEL`을 사용하며, 미설정이면 503이다. 분석 제공자에는 직무명, 경험 수준과 유형별 활동·수상 건수만 전송한다. 활동이나 직무 변경 시 분석은 유지하고 오래된 결과임을 표시한다. 생성 중 원본이 바뀌면 결과를 최신으로 표시하지 않는다. 홈은 프로필, 최근 활동, 일정, 공모전 목록·추천 API를 조합한다. 베타 화면의 상위 비율·배지·인기 순위는 기준 합의 후 계약을 잡는다.

## 캘린더·알림

| ID | 메서드·경로 | 상태 | 요청 → 성공 응답 |
| --- | --- | --- | --- |
| CAL-01 | GET /calendar/events 🔒 | 로컬 구현 | `from,to` 날짜 → 200 `{count,events}`. 조회 구간과 겹치는 일정 |
| CAL-02 | POST /calendar/events 🔒 | 로컬 구현 | `{title,start_date,end_date,contest_id?,memo?,device_event_id?}` → 201 `{event}` |
| CAL-03 | PATCH /calendar/events/{event_id} 🔒 | 로컬 구현 | UUID와 변경 필드 → 200 `{event}` |
| CAL-04 | DELETE /calendar/events/{event_id} 🔒 | 로컬 구현 | UUID → 204 |
| NOTI-01 | GET /notifications 🔒 | 로컬 구현 | `unread_only,limit,offset` → 200 `{count,total,unread_count,notifications}` |
| NOTI-02 | PATCH /notifications/{notification_id} 🔒 | 로컬 구현 | UUID와 `{"is_read":true}` → 200 `{notification}` |

일정은 종료일 ≥ 시작일. 시작·종료 시각, 장소, 종일, 알람은 기기 캘린더와 서버의 저장 책임을 합의한 뒤 확정한다. 알림 항목은 `id,contest_id,title,message,notification_type,is_read,created_at`. 푸시 전송은 필요 시 기기 토큰 등록·해제와 발송 정책을 별도 설계한다.

## 운영 적용

1. Supabase의 사용자 소유권 정책, 선택지 조회와 프로필 저장 함수를 확인하고 마이그레이션을 적용한다.
2. AI 분석용 서버 키와 모델을 설정하고 Render에 배포한다. 인증된 테스트 계정으로 Swagger에서 새 API를 검증한다.
3. 인기 검색어에는 집계 마이그레이션이 필요하다. 검색 결과가 있는 첫 페이지 요청만 집계하며, 등록된 공모전 키워드와 정확히 일치할 때 횟수만 저장한다. 서버용 Supabase 키를 사용한다.

현재 구현의 자세한 요청·응답 예시는 [API_SPEC.md](API_SPEC.md), 화면은 [Figma 완성본](https://www.figma.com/design/7pjvs3TjGC037rUagVlOs4/2026_%EC%86%A6%EC%B1%8C?node-id=823-1709) 참고.

### 공모전 추천 직무 태그 운영

수집기는 공고 제목과 상세 설명에 있는 개발 키워드를 온보딩 직무명으로 변환해 `job_tags`에 저장한다. 매칭 근거가 없으면 빈 배열을 유지한다. 승인 대기 목록에서 태그 후보를 확인할 수 있으며 승인 명령의 `--job-tag` 또는 `--clear-job-tags`로 정정할 수 있다.

기존 공고 후보는 `python -m crawlers.review_contest backfill-job-tags`로 확인한다. 확인 후 `--apply`를 추가하면 아직 태그가 비어 있는 승인·검토 대기 공고에만 저장한다.


추천은 희망 직무 태그 일치 3점, 도전 활동 유형 일치 2점, 최신 AI 분석의 보완 역량 일치 2점, 기존 활동 유형 일치 1점, 최근 북마크와 직무 태그 또는 분야 일치 1점을 더한다. 입문·초급은 공고에 명시된 입문 난이도에 1점을 더하고 심화 난이도에 1점을 뺀다. 중급·상급은 명시된 심화 난이도에 1점을 더한다. 난이도 근거가 없으면 난이도 점수를 적용하지 않는다. 오래된 AI 분석은 추천에 사용하지 않는다. 같은 점수에서는 마감일과 공고 ID 순서로 정렬한다.
