"""Test-only VaultRepository implementation. Each instance owns its records."""

from collections.abc import Iterable
from datetime import UTC, datetime
from threading import Lock

from app.schemas.vault import (
    JewelleryItemResponse,
    JewelleryProvenance,
    PrivateNoteUpdateResponse,
)


class InMemoryVaultRepository:
    def __init__(self, records: Iterable[tuple[str, JewelleryItemResponse]]) -> None:
        self._lock = Lock()
        self._records: dict[str, tuple[str, JewelleryItemResponse]] = {}
        for owner, item in records:
            self._require_customer(owner)
            if item.asset_uuid in self._records:
                raise ValueError("Duplicate test asset")
            self._records[item.asset_uuid] = (owner, item.model_copy(deep=True))

    @staticmethod
    def _require_customer(customer_id: str) -> None:
        if not isinstance(customer_id, str) or not customer_id.strip():
            raise ValueError("Customer identity required")

    def list_items(
        self, *, customer_id: str, provenance_type: JewelleryProvenance | None = None
    ) -> list[JewelleryItemResponse]:
        self._require_customer(customer_id)
        with self._lock:
            return [
                item.model_copy(deep=True)
                for owner, item in self._records.values()
                if owner == customer_id
                and (provenance_type is None or item.provenance_type == provenance_type)
            ]

    def _owned_item(self, customer_id: str, asset_uuid: str) -> JewelleryItemResponse | None:
        """Internal reference for use only while holding the lock."""
        self._require_customer(customer_id)
        record = self._records.get(asset_uuid)
        return record[1] if record and record[0] == customer_id else None

    def get_item(
        self, *, customer_id: str, asset_uuid: str
    ) -> JewelleryItemResponse | None:
        with self._lock:
            item = self._owned_item(customer_id, asset_uuid)
            return item.model_copy(deep=True) if item is not None else None

    def update_private_note(
        self, *, customer_id: str, asset_uuid: str, private_note: str | None
    ) -> PrivateNoteUpdateResponse | None:
        with self._lock:
            item = self._owned_item(customer_id, asset_uuid)
            if item is None:
                return None
            result = PrivateNoteUpdateResponse(
                asset_uuid=asset_uuid, private_note=private_note, updated_at=datetime.now(UTC)
            )
            item.private_note = result.private_note
            return result
