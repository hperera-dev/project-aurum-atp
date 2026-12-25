"""Customer vault payloads from Week 1 API contract sections 2 and 3.5."""

import re
from datetime import date
from decimal import Decimal
from enum import StrEnum
from typing import Annotated

from pydantic import AwareDatetime, BaseModel, BeforeValidator, ConfigDict, StrictInt, WithJsonSchema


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


def _fixed_scale(places: int):
    pattern = rf"^-?[0-9]+\.[0-9]{{{places}}}$"

    def validate(value: object) -> Decimal:
        if isinstance(value, str) and re.fullmatch(pattern, value):
            return Decimal(value)
        if isinstance(value, Decimal) and value.is_finite():
            # Internal Decimals may need padding. Never round away significant digits.
            fixed = Decimal(format(value, f".{places}f"))
            if fixed == value:
                return fixed
        raise ValueError(f"Expected exactly {places} decimal places")

    return Annotated[
        Decimal, BeforeValidator(validate),
        WithJsonSchema({"type": "string", "pattern": pattern}),
    ]


# Pydantic serializes the validated, fixed-scale Decimal as a JSON string.
GoldWeight = _fixed_scale(3)
LkrAmount = _fixed_scale(2)


class JewelleryItemResponse(BaseModel):
    asset_uuid: str
    issuer_org_name: str
    issuer_branch_name: str
    stock_sku: str
    provenance_type: JewelleryProvenance
    category: str
    fineness: StrictInt
    gross_weight_g: GoldWeight
    net_gold_weight_g: GoldWeight
    status: JewelleryStatus
    private_note: str | None
    studio_photo_url: str | None


class VaultResponse(BaseModel):
    rate_date: date
    daily_cbsl_24k_gram_lkr: LkrAmount
    daily_cbsl_22k_gram_lkr: LkrAmount
    total_net_gold_g: GoldWeight
    live_metal_value_lkr: LkrAmount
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
