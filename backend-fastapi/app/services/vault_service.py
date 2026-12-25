"""Customer vault business rules for Week 1 contract section 3.5."""

from collections.abc import Callable
from dataclasses import dataclass
from datetime import date
from decimal import Decimal, ROUND_HALF_UP
from typing import Protocol

from app.repositories.vault_repository import VaultRepository
from app.schemas.vault import (
    JewelleryItemResponse,
    JewelleryProvenance,
    JewelleryStatus,
    PrivateNoteUpdateRequest,
    PrivateNoteUpdateResponse,
    VaultResponse,
)

DISCLAIMER = (
    "Indicative metal value based on daily CBSL reference rate "
    "(excludes making charges and gemstones)."
)


class ReferenceRateError(ValueError):
    """A complete, valid reference rate snapshot is unavailable."""


class UnsupportedValuationError(ValueError):
    """The team has not specified a valuation rule for this item."""


@dataclass(frozen=True)
class GoldRates:
    rate_date: date
    rate_24k: Decimal
    rate_22k: Decimal


class GoldRateProvider(Protocol):
    def get_rates(self) -> GoldRates | None:
        """Return both LKR-per-gram rates for the same day, or None."""
        ...


def _rate_for_item(item: JewelleryItemResponse, rates: GoldRates) -> Decimal:
    # Until other statuses are specified, fail rather than omit or misprice items.
    if item.status != JewelleryStatus.ACTIVE_OWNED:
        raise UnsupportedValuationError("Unsupported ownership status")
    if item.fineness == 916:
        return rates.rate_22k
    if item.fineness == 999:
        return rates.rate_24k
    raise UnsupportedValuationError("Unsupported gold fineness")


class VaultService:
    def __init__(
        self,
        repository: VaultRepository,
        rate_provider: GoldRateProvider,
        *,
        rate_for_item: Callable[[JewelleryItemResponse, GoldRates], Decimal] = _rate_for_item,
    ) -> None:
        self._repository = repository
        self._rate_provider = rate_provider
        self._rate_for_item = rate_for_item

    def _get_rates(self) -> GoldRates:
        rates = self._rate_provider.get_rates()
        if rates is None or type(rates.rate_date) is not date:
            raise ReferenceRateError("Missing reference rates or rate date")
        for rate in (rates.rate_24k, rates.rate_22k):
            if not isinstance(rate, Decimal) or not rate.is_finite() or rate <= 0:
                raise ReferenceRateError("Expected positive, finite Decimal rates")
            if rate != Decimal(format(rate, ".2f")):
                raise ReferenceRateError("Reference rates cannot include fractional cents")
        return rates

    def get_vault(
        self, *, customer_id: str, provenance_type: JewelleryProvenance | None = None
    ) -> VaultResponse:
        """Provisionally calculate both totals over exactly the filtered items."""
        items = self._repository.list_items(
            customer_id=customer_id, provenance_type=provenance_type
        )
        rates = self._get_rates()
        weight = Decimal("0.000")
        value = Decimal("0")
        for item in items:
            weight += item.net_gold_weight_g
            value += item.net_gold_weight_g * self._rate_for_item(item, rates)

        # Round once after summing; half-cent ties round away from zero.
        return VaultResponse(
            rate_date=rates.rate_date,
            daily_cbsl_24k_gram_lkr=rates.rate_24k,
            daily_cbsl_22k_gram_lkr=rates.rate_22k,
            total_net_gold_g=weight,
            live_metal_value_lkr=value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP),
            valuation_disclaimer=DISCLAIMER,
            items=items,
        )

    def update_private_note(
        self, *, customer_id: str, asset_uuid: str, request: PrivateNoteUpdateRequest
    ) -> PrivateNoteUpdateResponse | None:
        """Use trusted identity separately; missing and non-owned both return None."""
        return self._repository.update_private_note(
            customer_id=customer_id, asset_uuid=asset_uuid, private_note=request.private_note
        )
