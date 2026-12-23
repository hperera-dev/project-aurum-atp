"""Core jewellery registration rules, independent of HTTP and Supabase."""
from datetime import datetime, timezone
import secrets
import string

from app.repositories.items_repository import ItemsRepository
from app.schemas.items import (
    ItemStatus, RegistrationRequest, RegistrationResponse, ShopStockResponse,
)


class InvalidWeightRange(ValueError):
    pass


class ItemsService:
    def __init__(self, repository: ItemsRepository):
        self._repository = repository

    def register(
        self, *, org_id: str, idempotency_key: str, request: RegistrationRequest,
    ) -> RegistrationResponse:
        if not 0 < request.net_gold_weight_g <= request.gross_weight_g:
            raise InvalidWeightRange

        def mint() -> RegistrationResponse:
            asset_uuid = "AU-" + "".join(
                secrets.choice(string.ascii_uppercase + string.digits) for _ in range(6)
            )
            return RegistrationResponse(
                asset_uuid=asset_uuid, issuer_org_id=org_id,
                issuer_branch_id=request.issuer_branch_id, stock_sku=request.stock_sku,
                physical_code_token="AUR-BLIND-" + secrets.token_hex(16).upper(),
                tier_type=request.tier_type, status=ItemStatus.IN_STOCK,
                created_at=datetime.now(timezone.utc),
            )

        return self._repository.register(
            org_id=org_id, idempotency_key=idempotency_key,
            request=request, make_response=mint,
        )

    def list_shop(
        self, *, org_id: str, status: ItemStatus | None, limit: int, offset: int,
    ) -> ShopStockResponse:
        return self._repository.list_shop(
            org_id=org_id, status=status, limit=limit, offset=offset,
        )
