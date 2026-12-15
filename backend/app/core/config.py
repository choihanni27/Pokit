
import os

import httpx
from dotenv import load_dotenv
from supabase import Client, ClientOptions, create_client

load_dotenv() # 환경변수 로드

SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_PUBLISHABLE_KEY")

#  Supabase 환경변수 확인
if not SUPABASE_URL or not SUPABASE_KEY:
    raise RuntimeError("Supabase 환경변수를 확인해 주세요.")

# Supabase 클라이언트 생성
supabase: Client = create_client(
    SUPABASE_URL,
    SUPABASE_KEY,
    options=ClientOptions(
        httpx_client=httpx.Client(timeout=httpx.Timeout(8.0, connect=3.0)),
    ),
)
