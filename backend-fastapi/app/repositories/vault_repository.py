"""Customer vault storage contract for Week 1 API section 3.5."""

from typing import Protocol

from app.schemas.vault import (
    JewelleryItemResponse,
    JewelleryProvenance,
    PrivateNoteUpdateResponse,
)


class VaultRepository(Protocol):
    """Callers supply a trusted customer identity. Reads return detached items."""

    def list_items(
        self, *, customer_id: str, provenance_type: JewelleryProvenance | None = None
    ) -> list[JewelleryItemResponse]:
        """Return only this customer's items matching the optional provenance."""
        ...

    def get_item(
        self, *, customer_id: str, asset_uuid: str
    ) -> JewelleryItemResponse | None:
        """Return None for both missing and non-owned assets."""
        ...

    def update_private_note(
        self, *, customer_id: str, asset_uuid: str, private_note: str | None
    ) -> PrivateNoteUpdateResponse | None:
        """Update only where both owner and asset match in one atomic operation.

        Return the saved note with a UTC timestamp, or None if no row matched.
        """
        ...
