import argparse
from getpass import getpass
import subprocess

import httpx
from supabase import AuthApiError

from app.core.config import supabase


def main():
    parser = argparse.ArgumentParser(description="Pokit 테스트 계정 인증 확인")
    parser.add_argument("--copy-token", action="store_true", help="Swagger용 토큰을 맥 클립보드에 복사")
    args = parser.parse_args()

    try:
        response = supabase.auth.sign_in_with_password({
            "email": input("테스트 계정 이메일: ").strip(),
            "password": getpass("비밀번호: "),
        })
    except (AuthApiError, httpx.HTTPError):
        parser.exit(1, "로그인에 실패했습니다. 이메일, 비밀번호와 Supabase 연결을 확인하세요.\n")
    if response.session is None:
        parser.exit(1, "로그인 세션을 받지 못했습니다.\n")

    token = response.session.access_token
    if args.copy_token:
        subprocess.run(["pbcopy"], input=token, text=True, check=True)
        print("Swagger Authorize에 붙여넣을 액세스 토큰을 클립보드에 복사했습니다.")
        return

    try:
        result = httpx.get(
            "http://127.0.0.1:8000/activities/me",
            headers={"Authorization": f"Bearer {token}"},
            timeout=10,
        )
    except httpx.HTTPError:
        parser.exit(1, "로컬 Pokit API 서버에 연결하지 못했습니다.\n")
    print("응답 코드:", result.status_code)


if __name__ == "__main__":
    main()
