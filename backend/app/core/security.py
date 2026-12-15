
import httpx
from supabase import AuthError, AuthRetryableError

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

from app.core.config import supabase

bearer_scheme = HTTPBearer()


def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme)
):
    token = credentials.credentials

    try:
        response = supabase.auth.get_user(token)
    except (AuthRetryableError, httpx.RequestError) as error:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="로그인 확인 서비스에 일시적으로 연결하지 못했습니다.",
        ) from error
    except AuthError:
        response = None

    if response is None or response.user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="유효하지 않거나 만료된 로그인 토큰입니다.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return response.user
