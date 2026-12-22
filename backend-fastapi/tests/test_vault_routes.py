"""Local-only Swagger preview and HTTP tests. All data and identities are fictional."""

from datetime import date, datetime, timedelta
from decimal import Decimal

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.routers.vault import VaultPrincipal, get_principal, get_vault_service, router
from app.schemas.vault import JewelleryItemResponse
from app.services.vault_service import GoldRates, VaultService
from .in_memory_vault import InMemoryVaultRepository


ITEMS = "/api/v1/vault/items"
NOTES = f"{ITEMS}/AU-000452/notes"


class TestRates:
    def get_rates(self):
        return GoldRates(date(2026, 12, 21), Decimal("34050.75"), Decimal("31213.25"))


def bare_app():
    app = FastAPI(title="AURUM vault • isolated test preview")
    app.include_router(router)
    return app


def create_test_app():
    app = bare_app()
    bangle = JewelleryItemResponse.model_validate({
        "asset_uuid": "AU-000452",
        "issuer_org_name": "Example Gold",
        "issuer_branch_name": "Test Harbour",
        "stock_sku": "#BG-9981",
        "provenance_type": "RETAILER_VERIFIED",
        "category": "Bangle",
        "fineness": 916,
        "gross_weight_g": "15.000",
        "net_gold_weight_g": "12.450",
        "status": "ACTIVE_OWNED",
        "private_note": "Gift",
        "studio_photo_url": None,
    })
    ring = JewelleryItemResponse.model_validate({
        **bangle.model_dump(),
        "asset_uuid": "AU-000454",
        "issuer_org_name": "Example Gems",
        "stock_sku": "#RG-3021",
        "category": "Ring",
        "provenance_type": "OWNER_REPORTED",
        "gross_weight_g": "4.200",
        "net_gold_weight_g": "3.500",
        "private_note": None,
    })
    other = bangle.model_copy(update={"asset_uuid": "B1", "private_note": "Beta only"})
    unsupported = ring.model_copy(update={"asset_uuid": "C1", "fineness": 750})
    repo = InMemoryVaultRepository([
        ("alpha", bangle), ("alpha", ring), ("beta", other), ("gamma", unsupported)
    ])
    service = VaultService(repo, TestRates())
    app.dependency_overrides[get_principal] = lambda: VaultPrincipal("alpha", "CUSTOMER")
    app.dependency_overrides[get_vault_service] = lambda: service
    return app


@pytest.fixture
def client():
    with TestClient(create_test_app()) as http:
        yield http


def test_multi_retailer_vault(client):
    response = client.get(ITEMS)
    assert response.status_code == 200
    assert response.headers["cache-control"] == "no-store"
    data = response.json()
    assert {i["issuer_org_name"] for i in data["items"]} == {"Example Gold", "Example Gems"}
    assert data["total_net_gold_g"] == "15.950"
    assert data["live_metal_value_lkr"] == "497851.34"
    assert data["daily_cbsl_22k_gram_lkr"] == "31213.25"
    assert data["daily_cbsl_24k_gram_lkr"] == "34050.75"
    assert data["rate_date"] == "2026-12-21"
    assert "customer_id" not in response.text


def test_empty(client):
    client.app.dependency_overrides[get_principal] = lambda: VaultPrincipal("empty", "CUSTOMER")
    response = client.get(ITEMS)
    assert response.status_code == 200
    assert response.json()["items"] == []
    assert response.json()["live_metal_value_lkr"] == "0.00"


@pytest.mark.parametrize("source, asset, weight", [
    ("RETAILER_VERIFIED", "AU-000452", "12.450"),
    ("OWNER_REPORTED", "AU-000454", "3.500"),
])
def test_filtered(client, source, asset, weight):
    response = client.get(ITEMS, params={"provenance_type": source})
    assert response.status_code == 200
    assert [i["asset_uuid"] for i in response.json()["items"]] == [asset]
    assert response.json()["total_net_gold_g"] == weight


def test_invalid_filter(client):
    assert client.get(ITEMS, params={"provenance_type": "OTHER"}).status_code == 422


@pytest.mark.parametrize("note", ["Updated gift", "", None])
def test_save_and_read_back(client, note, caplog):
    response = client.patch(NOTES, json={"private_note": note})
    assert response.status_code == 200
    assert response.headers["cache-control"] == "no-store"
    data = response.json()
    assert datetime.fromisoformat(data.pop("updated_at")).utcoffset() == timedelta(0)
    assert data == {"asset_uuid": "AU-000452", "private_note": note}
    items = client.get(ITEMS).json()["items"]
    assert next(i for i in items if i["asset_uuid"] == "AU-000452")["private_note"] == note
    assert "Updated gift" not in caplog.text


@pytest.mark.parametrize("payload", [
    {}, {"private_note": ["sensitive"]},
    {"private_note": "sensitive", "customer_id": "beta"},
    {"private_note": "sensitive", "owner_id": "beta"},
])
def test_invalid_patch_is_redacted_and_does_not_write(client, payload):
    before = client.get(ITEMS).json()
    response = client.patch(NOTES, json=payload)
    assert response.status_code == 422
    assert response.json() == {"detail": "Invalid vault request"}
    assert client.get(ITEMS).json() == before


def test_untrusted_identity_and_indistinguishable_misses(client):
    spoof = {"params": {"customer_id": "beta"}, "headers": {"X-Customer-ID": "beta"}}
    response = client.get(ITEMS, **spoof)
    assert response.status_code == 200
    assert "Beta only" not in response.text and "B1" not in response.text
    body = {"private_note": "sensitive"}
    foreign = client.patch(f"{ITEMS}/B1/notes", json=body, **spoof)
    missing = client.patch(f"{ITEMS}/missing/notes", json=body, **spoof)
    assert foreign.status_code == missing.status_code == 404
    assert foreign.content == missing.content
    assert foreign.json() == {"detail": "Jewellery item not found"}
    client.app.dependency_overrides[get_principal] = lambda: VaultPrincipal("beta", "CUSTOMER")
    assert client.get(ITEMS).json()["items"][0]["private_note"] == "Beta only"


def check_denied(client, status):
    headers = {"X-Customer-ID": "alpha", "X-Role": "CUSTOMER"}
    for response in (
        client.get(ITEMS, headers=headers),
        client.patch(NOTES, json={"private_note": "sensitive"}, headers=headers),
    ):
        assert response.status_code == status
        assert "sensitive" not in response.text
        assert "Gift" not in response.text


def test_no_overrides_fail_closed():
    with TestClient(bare_app()) as http:
        check_denied(http, 401)


def test_storage_unconfigured():
    app = bare_app()
    app.dependency_overrides[get_principal] = lambda: VaultPrincipal("alpha", "CUSTOMER")
    with TestClient(app) as http:
        check_denied(http, 503)


@pytest.mark.parametrize("role", ["ADMIN", "MANAGER", "SALES_STAFF"])
def test_non_customer(client, role):
    client.app.dependency_overrides[get_principal] = lambda: VaultPrincipal("alpha", role)
    check_denied(client, 403)


def test_missing_rates(client, monkeypatch):
    monkeypatch.setattr(TestRates, "get_rates", lambda self: None)
    response = client.get(ITEMS)
    assert response.status_code == 503
    assert response.json() == {"detail": "Gold reference rates unavailable"}
    assert client.patch(NOTES, json={"private_note": "Gift"}).status_code == 200


def test_unsupported_valuation(client):
    client.app.dependency_overrides[get_principal] = lambda: VaultPrincipal("gamma", "CUSTOMER")
    response = client.get(ITEMS)
    assert response.status_code == 409
    assert response.json() == {"detail": "Vault valuation unsupported"}


def test_preview_docs(client):
    assert client.get("/docs").status_code == 200
    paths = client.get("/openapi.json").json()["paths"]
    assert set(paths) == {ITEMS, f"{ITEMS}/{{asset_uuid}}/notes"}
    assert [p["name"] for p in paths[ITEMS]["get"]["parameters"]] == ["provenance_type"]
