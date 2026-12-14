
from getpass import getpass

import httpx

from app.core.config import supabase

email = input("테스트 계정 이메일: ")
password = getpass("비밀번호: ")

# Supabase 로그인
response = supabase.auth.sign_in_with_password({
    "email": email,
    "password": password
})

token = response.session.access_token
print(token)

# FastAPI 인증 API 요청
result = httpx.get(
    "http://127.0.0.1:8000/activities/me",
    headers={
        "Authorization": f"Bearer {token}"
    },
    timeout=10.0
)

print("HTTP 상태 코드:", result.status_code)
print("API 응답:", result.json())
