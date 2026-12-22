"""Week 1 retailer registration and blind stock contract (section 3.3)."""
import re
from decimal import Decimal
from enum import StrEnum
from typing import Annotated
from uuid import UUID

from pydantic import (
    AwareDatetime, BaseModel, BeforeValidator, ConfigDict, Field,
    StrictInt, WithJsonSchema, field_serializer, field_validator,
)


class TierType(StrEnum):
    DIGITAL = "TIER_1_DIGITAL"
    LASER = "TIER_2_LASER"


class ItemStatus(StrEnum):
    IN_STOCK = "IN_STOCK"
    PENDING_HANDOVER = "PENDING_HANDOVER"
    ACTIVE_OWNED = "ACTIVE_OWNED"
    PENDING_TRANSFER_HOLD = "PENDING_TRANSFER_HOLD"
    REPORTED_STOLEN = "REPORTED_STOLEN"
    RETIRED_MELTED = "RETIRED_MELTED"


_WEIGHT_PATTERN = r"^-?[0-9]+\.[0-9]{3}$"


def _weight(value: object) -> Decimal:
    if not isinstance(value, str) or not re.fullmatch(_WEIGHT_PATTERN, value):
        raise ValueError("Weight must be a decimal string with exactly three decimal places")
    return Decimal(value)


WeightInput = Annotated[
    Decimal,
    BeforeValidator(_weight),
    WithJsonSchema({"type": "string", "pattern": _WEIGHT_PATTERN, "examples": ["15.000"]}),
]
NonEmpty = Annotated[str, Field(min_length=1, pattern=r"\S")]


class RegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)
    issuer_branch_id: UUID
    stock_sku: NonEmpty
    category: NonEmpty
    fineness: Annotated[StrictInt, Field(ge=1, le=1000)]
    gross_weight_g: WeightInput
    net_gold_weight_g: WeightInput
    tier_type: TierType
    studio_photo_path: NonEmpty


class RegistrationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)
    asset_uuid: str
    issuer_org_id: str
    issuer_branch_id: UUID
    stock_sku: str
    physical_code_token: str
    tier_type: TierType
    status: ItemStatus
    created_at: AwareDatetime


class BlindStockItem(BaseModel):
    """Explicit allowlist. No customer, pricing, receipt or storage fields."""
    model_config = ConfigDict(extra="forbid", frozen=True)
    asset_uuid: str
    stock_sku: str
    category: str
    fineness: StrictInt
    gross_weight_g: Decimal
    net_gold_weight_g: Decimal
    status: ItemStatus
    created_at: AwareDatetime

    @field_validator("gross_weight_g", "net_gold_weight_g")
    @classmethod
    def reject_precision_loss(cls, value: Decimal) -> Decimal:
        if not value.is_finite() or Decimal(format(value, ".3f")) != value:
            raise ValueError("Stored weight exceeds three-decimal precision")
        return value

    @field_serializer("gross_weight_g", "net_gold_weight_g")
    def serialize_weight(self, value: Decimal) -> str:
        return format(value, ".3f")


class StockKPI(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)
    in_stock_count: int
    handovers_accepted_today: int
    pending_buyer_count: int


class ShopStockResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")
    kpi: StockKPI
    items: list[BlindStockItem]
