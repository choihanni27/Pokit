from collections.abc import Iterator
from types import SimpleNamespace
from typing import Annotated

import httpx
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials
from postgrest import SyncPostgrestClient
from postgrest.exceptions import APIError

from app.core.config import SUPABASE_KEY, SUPABASE_URL
from app.core.security import bearer_scheme, get_current_user


class UserDatabase:
    def __init__(self, client: SyncPostgrestClient, user_id: str):
        self.client = client
        self.user_id = user_id

    def owned(self, query, column: str = "user_id"):
        return query.eq(column, self.user_id)


def get_user_database(
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer_scheme)],
    user=Depends(get_current_user),
) -> Iterator[UserDatabase]:
    headers = {"apikey": SUPABASE_KEY, "Authorization": f"Bearer {credentials.credentials}"}
    with SyncPostgrestClient(
        f"{SUPABASE_URL}/rest/v1", headers=headers, http_client=httpx.Client(timeout=10),
    ) as client:
        yield UserDatabase(client, str(user.id))


Database = Annotated[UserDatabase, Depends(get_user_database)]


def execute(query, *, allow_out_of_range=False):
    try:
        return query.execute()
    except APIError as error:
        if allow_out_of_range and error.code == "PGRST103":
            return SimpleNamespace(data=[])
        if error.code == "23505":
            raise HTTPException(409, "이미 같은 항목이 존재합니다.") from error
        if error.code in {"23502", "23503", "23514", "22001", "22003", "22023"}:
            raise HTTPException(422, "입력값과 참조 항목을 확인하세요.") from error
        raise HTTPException(502, "데이터베이스 요청에 실패했습니다.") from error
    except httpx.HTTPError as error:
        raise HTTPException(502, "데이터베이스에 연결하지 못했습니다.") from error


def one(query):
    rows = execute(query).data
    if not rows:
        raise HTTPException(404, "항목을 찾을 수 없습니다.")
    return rows[0]


def page(query, offset: int, limit: int):
    # A separate count keeps the contract stable for offsets past the last row.
    total = execute(query.limit(0)).count or 0
    if offset >= total:
        return [], total
    return execute(query.range(offset, offset + limit - 1), allow_out_of_range=True).data, total


def all_rows(query):
    rows = []
    size = 100
    while True:
        batch = execute(query.range(len(rows), len(rows) + size - 1), allow_out_of_range=bool(rows)).data
        rows.extend(batch)
        if len(batch) < size:
            return rows
