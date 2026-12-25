from dataclasses import replace
from datetime import date
from decimal import Decimal
from unittest.mock import Mock

import pytest

from app.schemas.vault import (
    JewelleryItemResponse,
    JewelleryProvenance,
    JewelleryStatus,
    PrivateNoteUpdateRequest,
    PrivateNoteUpdateResponse,
    VaultResponse,
)
from app.services.vault_service import (
    GoldRateProvider,
    GoldRates,
    ReferenceRateError,
    UnsupportedValuationError,
    VaultService,
)

from .in_memory_vault import InMemoryVaultRepository


RATES = GoldRates(date(2026, 12, 21), Decimal("34050.75"), Decimal("31213.25"))


def item(asset, weight, fineness=916, *, retailer="Example A", note=None,
         provenance=JewelleryProvenance.RETAILER_VERIFIED,
         status=JewelleryStatus.ACTIVE_OWNED):
    return JewelleryItemResponse(
        asset_uuid=asset,
        issuer_org_name=retailer,
        issuer_branch_name="Test Branch",
        stock_sku=f"SKU-{asset}",
        provenance_type=provenance,
        category=asset,
        fineness=fineness,
        gross_weight_g=Decimal(weight),
        net_gold_weight_g=Decimal(weight),
        status=status,
        private_note=note,
        studio_photo_url=None,
    )


@pytest.fixture
def provider():
    source = Mock(spec=GoldRateProvider)
    source.get_rates.return_value = RATES
    return source


@pytest.fixture
def service(provider):
    repository = InMemoryVaultRepository([
        ("alpha", item("Bangle", "12.450", note="First gift")),
        ("alpha", item("Necklace", "10.200", retailer="Example B")),
        ("alpha", item("Ring", "3.500")),
        ("alpha", item("Earrings", "2.700", retailer="Example B")),
        ("beta", item("Pendant", "1.000", note="Beta secret")),
    ])
    return VaultService(repository, provider)


def test_flutter_portfolio(service, provider):
    vault = service.get_vault(customer_id="alpha")
    assert isinstance(vault, VaultResponse)
    assert len(vault.items) == 4
    assert {i.issuer_org_name for i in vault.items} == {"Example A", "Example B"}
    data = vault.model_dump(mode="json")
    assert data["total_net_gold_g"] == "28.850"
    assert data["live_metal_value_lkr"] == "900502.26"
    assert data["daily_cbsl_22k_gram_lkr"] == "31213.25"
    assert data["daily_cbsl_24k_gram_lkr"] == "34050.75"
    assert data["rate_date"] == "2026-12-21"
    assert data["valuation_disclaimer"] == (
        "Indicative metal value based on daily CBSL reference rate "
        "(excludes making charges and gemstones)."
    )
    provider.get_rates.assert_called_once_with()


def test_empty_vault(service):
    data = service.get_vault(customer_id="empty").model_dump(mode="json")
    assert data["items"] == []
    assert data["total_net_gold_g"] == "0.000"
    assert data["live_metal_value_lkr"] == "0.00"


def test_mixed_and_filtered_totals(provider):
    reported = JewelleryProvenance.OWNER_REPORTED
    repo = InMemoryVaultRepository([
        ("alpha", item("Ring", "2.000")),
        ("alpha", item("Chain", "1.000", 999, provenance=reported)),
        ("beta", item("Pendant", "3.000", provenance=reported)),
    ])
    service = VaultService(repo, provider)
    full = service.get_vault(customer_id="alpha")
    assert full.total_net_gold_g == Decimal("3.000")
    assert full.live_metal_value_lkr == Decimal("96477.25")
    filtered = service.get_vault(customer_id="alpha", provenance_type=reported)
    assert [i.asset_uuid for i in filtered.items] == ["Chain"]
    assert filtered.total_net_gold_g == Decimal("1.000")
    assert filtered.live_metal_value_lkr == Decimal("34050.75")


@pytest.mark.parametrize("count, expected", [(1, "624.27"), (2, "1248.53")])
def test_half_up_only_on_final_sum(provider, count, expected):
    # Each unrounded value is 624.265.
    repo = InMemoryVaultRepository([
        ("alpha", item(str(i), "0.0200")) for i in range(count)
    ])
    data = VaultService(repo, provider).get_vault(customer_id="alpha").model_dump(mode="json")
    assert data["live_metal_value_lkr"] == expected
    assert data["total_net_gold_g"] == ("0.020" if count == 1 else "0.040")


@pytest.mark.parametrize("snapshot", [
    None,
    replace(RATES, rate_date=None),
    replace(RATES, rate_22k=None),
    replace(RATES, rate_24k=Decimal("0")),
    replace(RATES, rate_22k=Decimal("-1")),
    replace(RATES, rate_24k=Decimal("NaN")),
    replace(RATES, rate_22k=Decimal("Infinity")),
    replace(RATES, rate_22k=Decimal("34050.755")),
    replace(RATES, rate_22k=1.5),
])
def test_reject_incomplete_or_invalid_rates(service, provider, snapshot):
    provider.get_rates.return_value = snapshot
    with pytest.raises(ReferenceRateError):
        service.get_vault(customer_id="alpha")


def test_unknown_fineness_requires_explicit_policy(provider):
    repo = InMemoryVaultRepository([("alpha", item("Ring", "1.000", 750))])
    with pytest.raises(UnsupportedValuationError, match="fineness"):
        VaultService(repo, provider).get_vault(customer_id="alpha")
    custom = VaultService(repo, provider, rate_for_item=lambda item, rates: Decimal("10"))
    assert custom.get_vault(customer_id="alpha").live_metal_value_lkr == Decimal("10.00")


@pytest.mark.parametrize("status", set(JewelleryStatus) - {JewelleryStatus.ACTIVE_OWNED})
def test_no_implicit_status_policy(provider, status):
    repo = InMemoryVaultRepository([("alpha", item("Chain", "2.000", status=status))])
    with pytest.raises(UnsupportedValuationError, match="status"):
        VaultService(repo, provider).get_vault(customer_id="alpha")


@pytest.mark.parametrize("note", ["Updated gift", "", None])
def test_note_update_and_retrieval(service, provider, note, caplog):
    result = service.update_private_note(
        customer_id="alpha", asset_uuid="Bangle",
        request=PrivateNoteUpdateRequest(private_note=note),
    )
    provider.get_rates.assert_not_called()
    assert isinstance(result, PrivateNoteUpdateResponse)
    assert result.asset_uuid == "Bangle"
    assert result.private_note == note
    assert "alpha" not in result.model_dump_json()
    assert "Updated gift" not in caplog.text
    items = service.get_vault(customer_id="alpha").items
    assert next(i.private_note for i in items if i.asset_uuid == "Bangle") == note


@pytest.mark.parametrize("asset", ["Pendant", "missing"])
def test_missing_and_foreign_notes_are_indistinguishable(service, asset):
    result = service.update_private_note(
        customer_id="alpha", asset_uuid=asset,
        request=PrivateNoteUpdateRequest(private_note="Unauthorized"),
    )
    assert result is None
    assert service.get_vault(customer_id="beta").items[0].private_note == "Beta secret"


def test_customer_isolation(service):
    alpha = service.get_vault(customer_id="alpha").model_dump_json()
    beta = service.get_vault(customer_id="beta").model_dump_json()
    assert "Beta secret" not in alpha and "Pendant" not in alpha
    assert "First gift" not in beta and "Bangle" not in beta
