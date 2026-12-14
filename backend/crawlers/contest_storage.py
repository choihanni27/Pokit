def insert_contests(supabase, rows):
    """Insert new source URLs atomically and return the inserted rows."""
    if not rows:
        return []
    return (
        supabase.table("contest")
        .upsert(rows, on_conflict="source_url", ignore_duplicates=True)
        .execute()
        .data
    )
