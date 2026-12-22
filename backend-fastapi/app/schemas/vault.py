"""Customer vault payloads from Week 1 API contract sections 2 and 3.5."""

from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Annotated

from pydantic import AwareDatetime, BaseModel, BeforeValidator, ConfigDict, StrictInt


class JewelleryProvenance(StrEnum):
    RETAILER_VERIFIED = "RETAILER_VERIFIED"
    OWNER_REPORTED = "OWNER_REPORTED"


class JewelleryStatus(StrEnum):
    IN_STOCK = "IN_STOCK"
    PENDING_HANDOVER = "PENDING_HANDOVER"
    ACTIVE_OWNED = "ACTIVE_OWNED"
    PENDING_TRANSFER_HOLD = "PENDING_TRANSFER_HOLD"
    REPORTED_STOLEN = "REPORTED_STOLEN"
    RETIRED_MELTED = "RETIRED_MELTED"


def _decimal_input(value: object) -> str | Decimal:
    # Numeric JSON literals can lose trailing zeros before validation.
    if not isinstance(value, (str, Decimal)):
        raise ValueError("Expected a decimal string or Decimal")
    return value


# Pydantic v2 serializes Decimal as a JSON string without rounding.
VaultDecimal = Annotated[Decimal, BeforeValidator(_decimal_input)]


class JewelleryItemResponse(BaseModel):
    asset_uuid: str
    issuer_org_name: str
    issuer_branch_name: str
    stock_sku: str
    provenance_type: JewelleryProvenance
    category: str
    fineness: StrictInt
    gross_weight_g: VaultDecimal
    net_gold_weight_g: VaultDecimal
    status: JewelleryStatus
    private_note: str | None
    studio_photo_url: str | None


class VaultResponse(BaseModel):
    rate_date: date
    daily_cbsl_24k_gram_lkr: VaultDecimal
    daily_cbsl_22k_gram_lkr: VaultDecimal
    total_net_gold_g: VaultDecimal
    live_metal_value_lkr: VaultDecimal
    valuation_disclaimer: str
    items: list[JewelleryItemResponse]


class PrivateNoteUpdateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    # Required key. Section 3.5 leaves clearing semantics unspecified, so
    # preserve both null and empty strings without converting between them.
    private_note: str | None


class PrivateNoteUpdateResponse(BaseModel):
    asset_uuid: str
    private_note: str | None
    updated_at: AwareDatetime
