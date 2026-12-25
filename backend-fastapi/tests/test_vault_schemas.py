import json
from datetime import date, timedelta
from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.schemas.vault import (
    JewelleryItemResponse,
    JewelleryProvenance,
    JewelleryStatus,
    PrivateNoteUpdateRequest,
    PrivateNoteUpdateResponse,
    VaultResponse,
)


ITEM = {
    "asset_uuid": "AU-000452",
    "issuer_org_name": "Vogue Jewellers Pvt Ltd",
    "issuer_branch_name": "Colombo 03",
    "stock_sku": "#BG-9981",
    "provenance_type": "RETAILER_VERIFIED",
    "category": "Bangle",
    "fineness": 916,
    "gross_weight_g": "15.000",
    "net_gold_weight_g": "12.450",
    "status": "ACTIVE_OWNED",
    "private_note": "Gift from Amma - Dec 2026",
    "studio_photo_url": None,
}

VAULT = {
    "rate_date": "2026-12-21",
    "daily_cbsl_24k_gram_lkr": "34050.75",
    "daily_cbsl_22k_gram_lkr": "31213.25",
    "total_net_gold_g": "28.850",
    "live_metal_value_lkr": "900502.26",
    "valuation_disclaimer": (
        "Indicative metal value based on daily CBSL reference rate "
        "(excludes making charges and gemstones)."
    ),
    "items": [ITEM],
}

UPDATED = {
    "asset_uuid": "AU-000452",
    "private_note": "Kept in BOC Kollupitiya locker",
    "updated_at": "2026-12-21T10:00:00Z",
}


def test_locked_enum_values():
    assert {p.value for p in JewelleryProvenance} == {
        "RETAILER_VERIFIED", "OWNER_REPORTED"
    }
    assert {s.value for s in JewelleryStatus} == {
        "IN_STOCK", "PENDING_HANDOVER", "ACTIVE_OWNED",
        "PENDING_TRANSFER_HOLD", "REPORTED_STOLEN", "RETIRED_MELTED",
    }


def test_item_response():
    item = JewelleryItemResponse.model_validate(ITEM)
    assert item.provenance_type is JewelleryProvenance.RETAILER_VERIFIED
    assert item.status is JewelleryStatus.ACTIVE_OWNED
    assert isinstance(item.gross_weight_g, Decimal)
    assert json.loads(item.model_dump_json()) == ITEM


def test_nullable_item_fields():
    item = JewelleryItemResponse.model_validate({**ITEM, "private_note": None})
    assert item.private_note is None
    assert item.studio_photo_url is None


def test_complete_vault_round_trip():
    vault = VaultResponse.model_validate_json(json.dumps(VAULT))
    assert vault.rate_date == date(2026, 12, 21)
    assert isinstance(vault.items[0], JewelleryItemResponse)
    assert isinstance(vault.live_metal_value_lkr, Decimal)
    assert json.loads(vault.model_dump_json()) == VAULT


def test_empty_vault():
    vault = VaultResponse.model_validate({
        **VAULT, "items": [], "total_net_gold_g": "0.000",
        "live_metal_value_lkr": "0.00",
    })
    assert vault.items == []


def test_decimal_precision_from_python_and_json():
    vault = VaultResponse.model_validate({
        **VAULT,
        "live_metal_value_lkr": Decimal("12345678901234567890.10"),
        "daily_cbsl_24k_gram_lkr": "34050.00",
    })
    data = json.loads(vault.model_dump_json())
    assert data["live_metal_value_lkr"] == "12345678901234567890.10"
    assert data["daily_cbsl_24k_gram_lkr"] == "34050.00"
    assert data["total_net_gold_g"] == "28.850"
    assert data["items"][0]["gross_weight_g"] == "15.000"


@pytest.mark.parametrize("note", [UPDATED["private_note"], "", None, "  hello  ", "x" * 10000])
def test_required_note_preserves_supplied_value(note):
    request = PrivateNoteUpdateRequest(private_note=note)
    assert json.loads(request.model_dump_json()) == {"private_note": note}


def test_note_response_utc():
    response = PrivateNoteUpdateResponse.model_validate(UPDATED)
    assert response.updated_at.utcoffset() == timedelta(0)
    assert json.loads(response.model_dump_json()) == UPDATED


@pytest.mark.parametrize("field", ["customer_id", "owner_id", "ownership", "asset_uuid", "extra"])
def test_patch_rejects_extra_fields(field):
    with pytest.raises(ValidationError) as exc:
        PrivateNoteUpdateRequest.model_validate({"private_note": "Gift", field: "other"})
    assert exc.value.errors()[0]["type"] == "extra_forbidden"
    assert exc.value.errors()[0]["loc"] == (field,)


@pytest.mark.parametrize(
    "schema, payload, field",
    [
        (PrivateNoteUpdateRequest, {}, "private_note"),
        (PrivateNoteUpdateRequest, {"private_note": 123}, "private_note"),
        (PrivateNoteUpdateResponse, {**UPDATED, "updated_at": "2026-12-21T10:00:00"}, "updated_at"),
        (VaultResponse, {**VAULT, "rate_date": "2026-02-30"}, "rate_date"),
        (VaultResponse, {**VAULT, "items": {}}, "items"),
        (VaultResponse, {**VAULT, "live_metal_value_lkr": 1.23}, "live_metal_value_lkr"),
        (JewelleryItemResponse, {**ITEM, "status": "SOLD"}, "status"),
        (JewelleryItemResponse, {**ITEM, "provenance_type": "OTHER"}, "provenance_type"),
        (JewelleryItemResponse, {**ITEM, "asset_uuid": 452}, "asset_uuid"),
        (JewelleryItemResponse, {**ITEM, "fineness": "916"}, "fineness"),
        (JewelleryItemResponse, {**ITEM, "gross_weight_g": "15 g"}, "gross_weight_g"),
    ],
)
def test_invalid_input(schema, payload, field):
    with pytest.raises(ValidationError) as exc:
        schema.model_validate(payload)
    assert exc.value.errors()[0]["loc"] == (field,)


@pytest.mark.parametrize("field", ["gross_weight_g", "net_gold_weight_g", "total_net_gold_g"])
@pytest.mark.parametrize("invalid", ["15.0", "12.4509", "15.00", "15.0000", Decimal("1.0001")])
def test_weight_precision(field, invalid):
    schema, payload = (VaultResponse, VAULT) if field in VAULT else (JewelleryItemResponse, ITEM)
    with pytest.raises(ValidationError) as exc:
        schema.model_validate({**payload, field: invalid})
    assert exc.value.errors()[0]["loc"] == (field,)


@pytest.mark.parametrize("field", [
    "daily_cbsl_24k_gram_lkr", "daily_cbsl_22k_gram_lkr", "live_metal_value_lkr",
])
@pytest.mark.parametrize("invalid", ["34050.7", "34050.755", "0.000", Decimal("0.001")])
def test_lkr_precision(field, invalid):
    with pytest.raises(ValidationError) as exc:
        VaultResponse.model_validate({**VAULT, field: invalid})
    assert exc.value.errors()[0]["loc"] == (field,)


@pytest.mark.parametrize("invalid", [
    "NaN", "Infinity", "-Infinity", "1e3", "1.00e+2", "1.000e0", " 1.00", "1.000\n",
    "1_0.00", "1,000.000", "1", "", None, True, 1, 1.5, Decimal("NaN"), Decimal("Infinity"),
])
def test_invalid_decimals_rejected_for_both_scales(invalid):
    for field in ("total_net_gold_g", "live_metal_value_lkr"):
        with pytest.raises(ValidationError) as exc:
            VaultResponse.model_validate({**VAULT, field: invalid})
        assert exc.value.errors()[0]["loc"] == (field,)


def test_fixed_format_for_internal_decimals_and_zero():
    vault = VaultResponse.model_validate({
        **VAULT, "daily_cbsl_24k_gram_lkr": Decimal("1E+3"),
        "daily_cbsl_22k_gram_lkr": Decimal("123.4"),
        "total_net_gold_g": Decimal("0E-9"), "live_metal_value_lkr": Decimal(0),
        "items": [{**ITEM, "gross_weight_g": Decimal("15"), "net_gold_weight_g": "0.000"}],
    })
    data = json.loads(vault.model_dump_json())
    assert data["daily_cbsl_24k_gram_lkr"] == "1000.00"
    assert data["daily_cbsl_22k_gram_lkr"] == "123.40"
    assert data["live_metal_value_lkr"] == "0.00"
    assert data["total_net_gold_g"] == "0.000"
    assert data["items"][0]["gross_weight_g"] == "15.000"
    assert data["items"][0]["net_gold_weight_g"] == "0.000"
