from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, status

from app.auth import require_permission
from app.schemas import Account

router = APIRouter(prefix="/api1", tags=["API №1"], dependencies=[Depends(require_permission("api1"))])

ACCOUNTS = {
    1: Account(account_id=1, currency="UAH", balance="1000.00"),
    2: Account(account_id=2, currency="USD", balance="300.00"),
}


@router.get("/accounts")
def list_accounts() -> list[Account]:
    return list(ACCOUNTS.values())


@router.get("/accounts/{account_id}")
def get_account(account_id: Annotated[int, Path(gt=0)]) -> Account:
    if account_id not in ACCOUNTS:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Рахунок не знайдено")
    return ACCOUNTS[account_id]
