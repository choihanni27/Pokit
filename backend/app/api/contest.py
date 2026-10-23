
from fastapi import APIRouter, HTTPException

from app.core.config import supabase

router = APIRouter(
    prefix="/contest",
    tags=["공고"]
)


@router.get("")
def get_contests():
    try:
        response = (
            supabase.table("contest")
            .select(
                "id, title, organizer, category, "
                "application_deadline, source_url"
            )
            .eq("review_status", "approved")
            .order("application_deadline")
            .limit(50)
            .execute()
        )

        return {
            "count": len(response.data),
            "contests": response.data
        }

    except Exception:
        raise HTTPException(
            status_code=503,
            detail="공고 정보를 불러오지 못했습니다."
        )
