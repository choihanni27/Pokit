# Pokit 백엔드 API 명세서

API 버전은 `0.1.0`입니다. 현재 FastAPI 소스와 저장소의 SQL 마이그레이션을 기준으로 작성했습니다.

- 로컬 기본 주소는 `http://127.0.0.1:8000`입니다.
- Swagger UI는 `/docs`, OpenAPI JSON은 `/openapi.json`에서 확인할 수 있습니다.
- 요청과 응답은 JSON입니다. 활동 등록 요청에는 `Content-Type: application/json`을 포함합니다.
- 날짜는 `YYYY-MM-DD`, 생성·수정 시각은 시간대가 포함된 ISO 8601 문자열로 다룹니다.

## 엔드포인트

| 메서드 | 경로 | 인증 | 성공 | 용도 |
| --- | --- | --- | --- | --- |
| GET | `/` | 공개 | 200 | 서비스 이름 확인 |
| GET | `/health` | 공개 | 200 | FastAPI 응답 확인 |
| GET | `/schools?keyword=미림` | 공개 | 200 | 학교 이름 검색 |
| GET | `/contest` | 공개 | 200 | 승인된 공모전 목록 조회 |
| GET | `/contest/{contest_id}` | 공개 | 200 | 승인된 공모전 상세 조회 |
| GET | `/auth/me` | Bearer | 200 | 로그인 계정 조회 |
| GET | `/activities/me` | Bearer | 200 | 내 활동 목록 조회 |
| POST | `/activities` | Bearer | 201 | 내 활동 등록 |

## 인증

Flutter에서 Supabase Auth로 로그인한 뒤 세션의 Access Token을 인증이 필요한 요청에 보냅니다.

```http
Authorization: Bearer <access_token>
```

서버는 토큰으로 확인한 계정 ID를 활동의 조회 조건과 등록 시 `user_id`에 사용합니다. 활동 등록 본문에는 `user_id`를 보내지 않습니다.

검증에 실패한 토큰은 `401`과 `WWW-Authenticate: Bearer`를 반환합니다. 인증 헤더 누락이나 잘못된 인증 스킴은 FastAPI의 `HTTPBearer`가 처리합니다.

## 서비스 상태

`GET /`는 `{"message":"Pokit Backend API"}`를 반환합니다. `GET /health`는 `{"status":"ok"}`를 반환하며 FastAPI의 응답 여부를 확인할 때 사용합니다.

## 학교 검색

`GET /schools?keyword=미림`

`keyword`는 필수 쿼리 문자열입니다. 길이는 2~50자이며 앞뒤 공백을 제거한 뒤에도 2자 이상이어야 합니다. NEIS의 첫 페이지에서 최대 100건을 받아 학교명에 검색어가 포함된 항목만 반환합니다. `count`는 응답 배열의 길이입니다. 결과가 없으면 `{"count":0,"schools":[]}`를 반환합니다.

```json
{
  "count": 1,
  "schools": [
    {
      "school_name": "미림마이스터고등학교",
      "school_code": "7011569",
      "education_office_code": "B10",
      "education_office_name": "서울특별시교육청",
      "address": null,
      "school_type": "고등학교"
    }
  ]
}
```

학교명은 문자열이며 나머지 값은 NEIS 응답에 따라 문자열 또는 `null`입니다. 학교 코드와 교육청 코드는 문자열로 처리합니다.

## 공모전 목록

`GET /contest`는 승인 공고를 조회합니다. 기본값은 신청 마감일 오름차순과 50건입니다. `count`는 이번 응답의 공고 수이고 `total`은 페이지 적용 전 검색 결과 수입니다.

- `q`는 공고 제목 부분 검색입니다. 앞뒤 공백을 제거하며 최대 100자입니다. 별표는 지원하지 않습니다.
- `category`는 분야 필터입니다. 프런트 목록에는 대상 또는 활동 유형 필터를 사용하지 않습니다.
- `recruitment_status`는 접수 상태 필터이며, 공고 목록과 상세에서도 같은 상태 값을 제공합니다.

| 값 | 한국 시간 날짜 기준 |
| --- | --- |
| `open` | 접수가 시작됐거나 시작일 정보가 없으며, 마감이 4일 이상 남음 |
| `closing_soon` | 접수 중이며 내일부터 3일 이내 마감 |
| `closes_today` | 오늘 마감 |
| `upcoming` | 접수 시작일이 아직 오지 않음 |
| `closed` | 마감일이 지남 |
| `unknown` | 마감일을 확인할 수 없음 |

마감일이 알려져 있고 시작일이 비어 있으면 마감일을 기준으로 상태를 안내합니다. 날짜가 바뀌면 다음 조회부터 상태가 자동으로 바뀝니다.
- `deadline_from`, `deadline_to`는 마감일 범위의 양 끝 날짜를 포함합니다.
- `sort`는 `deadline` 또는 `newest`입니다. `newest`는 등록 시각 내림차순입니다.
- `limit`은 1~100, `offset`은 기본 0입니다. 검색 결과가 없거나 마지막 페이지를 넘으면 빈 배열을 반환합니다.

```json
{
  "count": 1,
  "total": 1,
  "contests": [
    {
      "id": "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
      "title": "청소년 소프트웨어 공모전",
      "organizer": "예시 기관",
      "category": "기타",
      "application_deadline": "2027-01-24",
      "source_url": "https://example.com/contest/1",
      "poster_url": "https://example.com/contest/1/poster.jpg"
    }
  ]
}
```

`organizer`, `application_deadline`, `poster_url`은 `null`일 수 있습니다. `poster_url`은 포스터 이미지 링크입니다. `source_url`은 DB에 저장된 출처 링크이며, 실제 신청 페이지인지 여부는 공고별로 확인해야 합니다.

## 인기 공모전 검색어

`GET /contest/search-trends?limit=10`은 한국 시간 기준 최근 7일 동안의 인기 검색어를 집계 순으로 반환합니다. `limit`은 기본 10, 최대 20입니다. 집계가 없으면 `{"keywords":[]}`를 반환합니다.

검색 결과가 있는 첫 페이지 요청에서, 등록된 키워드와 일치하는 검색만 집계합니다. 날짜별 키워드와 횟수만 저장합니다. 검색 횟수 집계에는 서버용 Supabase 키가 필요합니다.

## 공모전 상세

`GET /contest/{contest_id}`는 UUID와 일치하는 승인 공고를 `{"contest": {...}}`로 반환합니다. 목록 필드에 `description`, `target_audience`, `high_school_eligible`, `application_start`, `activity_start`, `activity_end`가 포함됩니다. 공고에 값이 없는 선택 필드는 `null`로 반환될 수 있습니다. `awards`는 시상 내역, `contact`는 문의처, `application_method`는 접수 방법, `competition_schedule`은 심사·발표 등 대회 일정입니다. 네 필드는 줄바꿈이 포함된 문자열 또는 `null`입니다.

미승인 또는 존재하지 않는 공고는 `404`, 잘못된 UUID는 `422`, Supabase 조회 실패는 `503`입니다.

### 씽굿 공모전 수집

`python -m crawlers.thinkgood --limit 5`로 후보를 확인합니다. 기획/아이디어 또는 게임/소프트웨어 분야, 고등학생 응모 대상, 접수 중 또는 마감 임박 조건을 모두 충족해야 합니다. 외부 원문 링크가 있는 후보만 포함합니다. `--save`를 붙이면 검토 대기로 저장하고, 위비티에서 이미 저장한 것과 동일한 `source_url`이 있으면 새 행을 만들지 않습니다. 공개 전에는 원문에서 참가 자격을 확인합니다.

### 운영자 공고 검토

서버용 Supabase 키가 설정된 백엔드 터미널에서 실행합니다. 목록의 공고 ID와 공식 공고를 확인한 뒤 승인 또는 반려합니다. 승인은 주최사가 있고 마감일이 지나지 않은 검토 대기 공고에 적용됩니다. `--verified`는 운영자가 공식 출처, 기간, 고등학생 참가 자격 및 중복 여부를 확인했다는 뜻입니다.

```bash
python -m crawlers.review_contest list
python -m crawlers.review_contest approve <공고_UUID> --verified
python -m crawlers.review_contest reject <공고_UUID>
```

## 로그인 계정 조회

`GET /auth/me`는 Bearer 토큰으로 확인한 계정의 ID와 이메일을 반환합니다.

```json
{
  "id": "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb",
  "email": "student@example.com"
}
```

## 활동 목록 조회

`GET /activities/me`는 로그인한 사용자의 활동을 등록 시각 내림차순으로 반환합니다. 쿼리 파라미터는 없습니다. 응답은 `{"count":0,"activities":[]}` 형태이며, 활동이 있으면 배열에 아래 활동 객체가 들어갑니다.

## 활동 등록

`POST /activities` 요청에는 `category`와 `title`이 필요합니다.

| 필드 | 타입 | 조건 |
| --- | --- | --- |
| `category` | 문자열 | 필수. `프로젝트`, `공모전`, `대외활동`, `해커톤`, `자격증`, `기타` 중 하나 |
| `title` | 문자열 | 필수. 1~100자 |
| `description` | 문자열 | 최대 3,000자. 기본값은 빈 문자열 |
| `start_date`, `end_date`, `acquired_date` | 날짜 문자열 또는 `null` | 선택 |
| `role`, `tech_stack`, `link` | 문자열 또는 `null` | 선택. `tech_stack`은 단일 문자열 |
| `organizer`, `result`, `issuer`, `award_name` | 문자열 또는 `null` | 선택 |
| `is_awarded` | 불리언 | 기본값은 `false` |

두 활동 날짜를 모두 보내면 종료일은 시작일과 같거나 이후여야 합니다. 수상 여부가 `true`이면 공백만으로 이루어지지 않은 수상명이 필요합니다. 자격증의 수상 여부는 `false`여야 합니다. 이 조건들은 저장소의 DB 제약에 정의되어 있습니다.

요청 예시

```json
{
  "category": "프로젝트",
  "title": "학교 일정 앱 만들기",
  "start_date": "2026-11-01",
  "tech_stack": "Flutter, Dart"
}
```

성공 응답 예시

```json
{
  "message": "활동이 등록되었습니다.",
  "activity": {
    "id": "cccccccc-cccc-4ccc-8ccc-cccccccccccc",
    "user_id": "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb",
    "category": "프로젝트",
    "title": "학교 일정 앱 만들기",
    "description": "",
    "start_date": "2026-11-01",
    "end_date": null,
    "role": null,
    "tech_stack": "Flutter, Dart",
    "link": null,
    "organizer": null,
    "result": null,
    "issuer": null,
    "acquired_date": null,
    "is_awarded": false,
    "award_name": null,
    "created_at": "2026-11-01T10:00:00+00:00",
    "updated_at": "2026-11-01T10:00:00+00:00"
  }
}
```

목록과 등록 응답의 활동 객체는 Supabase에서 반환한 행입니다. 등록 후 Supabase가 빈 배열을 반환하는 경우 현재 코드는 `activity: null`을 반환합니다.

## 오류 응답

애플리케이션 오류 응답은 `{"detail":"오류 메시지"}` 형태입니다. FastAPI의 요청 검증 오류는 `detail`에 필드별 오류 배열이 들어갈 수 있습니다.

| HTTP 상태 | 대상 | 발생 조건 |
| --- | --- | --- |
| 400 | 활동 등록 | Supabase가 입력값이나 DB 제약 위반 등으로 400, 409, 422를 반환 |
| 401 | 인증 필요 API | 토큰 검증 실패 |
| 422 | 학교 검색, 활동 등록 | 검색어 누락·길이 오류 또는 활동 요청 본문 검증 실패 |
| 502 | 학교 검색 | NEIS 요청 또는 응답 처리 실패 |
| 502 | 활동 조회·등록 | Supabase 연결·조회·저장 실패 |
| 503 | 학교 검색 | NEIS API 키 미설정 |
| 503 | 공모전 조회 | Supabase 공고 조회 실패 |

## 현재 연동 범위

별도 FastAPI 엔드포인트가 아직 없는 기능은 회원가입·로그인·이메일 OTP, 프로필·온보딩, 활동 수정·삭제, AI 분석, 공모전 추천, 북마크, 캘린더, 알림입니다. 위비티 수집은 별도 스크립트이며 API 목록에 포함되지 않습니다.

학교 검색의 실제 요청은 `GET /schools?keyword=<검색어>`입니다. `app/main.py`에 쿼리 문자열까지 경로에 적힌 예시 선언도 남아 있습니다.

구현 근거는 [앱 진입점](app/main.py), [인증](app/core/security.py), [학교 검색](app/api/schools.py), [공모전](app/api/contest.py), [활동](app/api/activities.py)에서 확인할 수 있습니다.
