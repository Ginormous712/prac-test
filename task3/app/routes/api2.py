from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, status

from app.auth import require_permission
from app.schemas import Transfer

router = APIRouter(prefix="/api2", tags=["API №2"], dependencies=[Depends(require_permission("api2"))])

TRANSFERS = {
    1: Transfer(
        transfer_id=1,
        from_account_id=1,
        to_account_id=2,
        amount="100.00",
        created_at="2026-01-15T10:30:00Z",
    ),
}


@router.get("/transfers")
def list_transfers() -> list[Transfer]:
    return list(TRANSFERS.values())


@router.get("/transfers/{transfer_id}")
def get_transfer(transfer_id: Annotated[int, Path(gt=0)]) -> Transfer:
    if transfer_id not in TRANSFERS:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Переказ не знайдено")
    return TRANSFERS[transfer_id]
