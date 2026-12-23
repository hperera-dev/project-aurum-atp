"""Atomic registration and scoped blind-inventory persistence boundary.

The shared Supabase adapter must implement this protocol using one transaction
(including branch ownership, idempotency, both uniqueness checks, Triple
Binding and REGISTERED AuditEvent). The isolated adapter below is for Week 1
tests/preview only; it is deliberately never the router's default.
"""
from collections.abc import Callable, Mapping
from dataclasses import dataclass
from datetime import datetime
from hashlib import sha256
import json
from threading import RLock
from typing import Protocol
from uuid import UUID

from app.schemas.items import (
    BlindStockItem, ItemStatus, RegistrationRequest, RegistrationResponse,
    ShopStockResponse, StockKPI,
)


class ItemRepositoryError(Exception):
    pass


class DuplicateSKU(ItemRepositoryError):
    pass


class IdempotencyConflict(ItemRepositoryError):
    pass


class BranchAccessDenied(ItemRepositoryError):
    pass


class IdentityAllocationError(ItemRepositoryError):
    pass


@dataclass(frozen=True)
class RegisteredItem:
    request: RegistrationRequest
    response: RegistrationResponse


@dataclass(frozen=True)
class AuditEvent:
    asset_uuid: str
    org_id: str
    event_type: str
    created_at: datetime
    previous_hash: str | None
    current_hash: str


class ItemsRepository(Protocol):
    def register(
        self, *, org_id: str, idempotency_key: str, request: RegistrationRequest,
        make_response: Callable[[], RegistrationResponse],
    ) -> RegistrationResponse:
        """Atomic operation; replay stored response for same org/key/payload.

        A reused key with different payload conflicts. Resolve identifiers
        under uniqueness constraints, verify branch belongs to the org, and
        create physical code, item, audit and idempotency record together.
        """
        ...

    def list_shop(
        self, *, org_id: str, status: ItemStatus | None, limit: int, offset: int,
    ) -> ShopStockResponse:
        """Organization-scoped snapshot; KPI is independent of pagination."""
        ...


class InMemoryItemsRepository:
    """Process-local adapter. Do not use as persistent production storage."""

    def __init__(self, *, branches: Mapping[UUID, str]):
        self._branches = dict(branches)
        self._records: dict[str, RegisteredItem] = {}
        self._skus: set[tuple[str, str]] = set()
        self._physical_tokens: set[str] = set()
        self._idempotency: dict[tuple[str, str], tuple[str, RegistrationResponse]] = {}
        self._audit: list[AuditEvent] = []
        self._lock = RLock()

    def register(
        self, *, org_id: str, idempotency_key: str, request: RegistrationRequest,
        make_response: Callable[[], RegistrationResponse],
    ) -> RegistrationResponse:
        payload = json.dumps(request.model_dump(mode="json"), sort_keys=True, separators=(",", ":"))
        fingerprint = sha256(payload.encode()).hexdigest()
        scope = (org_id, idempotency_key)
        sku = (org_id, request.stock_sku)
        with self._lock:
            if self._branches.get(request.issuer_branch_id) != org_id:
                raise BranchAccessDenied
            previous = self._idempotency.get(scope)
            if previous is not None:
                original_fingerprint, response = previous
                if original_fingerprint != fingerprint:
                    raise IdempotencyConflict
                return response
            if sku in self._skus:
                raise DuplicateSKU

            for _ in range(20):
                response = make_response()
                if (response.asset_uuid not in self._records
                        and response.physical_code_token not in self._physical_tokens):
                    break
            else:
                raise IdentityAllocationError

            # This is the first event for a new asset. DB adapter delegates
            # canonical hash-chain enforcement to the shared migration.
            audit_body = {
                "asset_uuid": response.asset_uuid, "org_id": org_id,
                "event_type": "REGISTERED", "created_at": response.created_at.isoformat(),
                "previous_hash": None,
            }
            digest = sha256(json.dumps(audit_body, sort_keys=True, separators=(",", ":")).encode()).hexdigest()
            event = AuditEvent(
                response.asset_uuid, org_id, "REGISTERED", response.created_at, None, digest,
            )
            # Everything above is prepared before mutating state.
            self._records[response.asset_uuid] = RegisteredItem(request, response)
            self._skus.add(sku)
            self._physical_tokens.add(response.physical_code_token)
            self._audit.append(event)
            self._idempotency[scope] = (fingerprint, response)
            return response

    def list_shop(
        self, *, org_id: str, status: ItemStatus | None, limit: int, offset: int,
    ) -> ShopStockResponse:
        with self._lock:
            records = [r for r in self._records.values() if r.response.issuer_org_id == org_id]
            # This adapter supports registration only, so there are no completed
            # handover events. A shared DB adapter must calculate actual KPI data.
            kpi = StockKPI(
                in_stock_count=sum(r.response.status == ItemStatus.IN_STOCK for r in records),
                handovers_accepted_today=0,
                pending_buyer_count=sum(r.response.status == ItemStatus.PENDING_HANDOVER for r in records),
            )
            matching = sorted(
                (r for r in records if status is None or r.response.status == status),
                key=lambda r: (r.response.created_at, r.response.asset_uuid), reverse=True,
            )
            items = [
                BlindStockItem(
                    asset_uuid=r.response.asset_uuid, stock_sku=r.request.stock_sku,
                    category=r.request.category, fineness=r.request.fineness,
                    gross_weight_g=r.request.gross_weight_g,
                    net_gold_weight_g=r.request.net_gold_weight_g,
                    status=r.response.status, created_at=r.response.created_at,
                )
                for r in matching[offset:offset + limit]
            ]
            return ShopStockResponse(kpi=kpi, items=items)

    def audit_events(self) -> tuple[AuditEvent, ...]:
        """Test-only snapshot, never exposed as an HTTP endpoint."""
        with self._lock:
            return tuple(self._audit)
