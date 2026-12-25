from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class Account(BaseModel):
    account_id: int
    currency: str
    balance: Decimal


class Transfer(BaseModel):
    transfer_id: int
    from_account_id: int
    to_account_id: int
    amount: Decimal
    created_at: datetime
