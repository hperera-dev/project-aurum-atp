"""Week 1 contract tests; fictional organizations and in-memory persistence."""
from concurrent.futures import ThreadPoolExecutor
from decimal import Decimal
from uuid import UUID

from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
import pytest
from pydantic import ValidationError

from app.repositories.items_repository import InMemoryItemsRepository
from app.routers.items import ItemsPrincipal, get_items_service, get_principal, router
from app.schemas.items import BlindStockItem, RegistrationRequest
from app.services.items_service import ItemsService

ITEMS = "/api/v1/items"
SHOP = f"{ITEMS}/shop"
BRANCH_A = UUID("550e8400-e29b-41d4-a716-446655440001")
BRANCH_B = UUID("550e8400-e29b-41d4-a716-446655440002")
ORG_A = "550e8400-e29b-41d4-a716-446655440010"
ORG_B = "550e8400-e29b-41d4-a716-446655440020"
PAYLOAD = {
    "issuer_branch_id": str(BRANCH_A),
    "stock_sku": "#BG-9981",
    "category": "Bangle",
    "fineness": 916,
    "gross_weight_g": "15.000",
    "net_gold_weight_g": "12.450",
    "tier_type": "TIER_2_LASER",
    "studio_photo_path": "org/items/bg-9981.jpg",
}
BLIND_KEYS = {
    "asset_uuid", "stock_sku", "category", "fineness",
    "gross_weight_g", "net_gold_weight_g", "status", "created_at",
}
REG_KEYS = {
    "asset_uuid", "issuer_org_id", "issuer_branch_id", "stock_sku",
    "physical_code_token", "tier_type", "status", "created_at",
}


def make_app(repo):
    app = FastAPI()
    app.include_router(router)
    app.dependency_overrides[get_principal] = lambda: ItemsPrincipal(ORG_A, "SALES_STAFF")
    service = ItemsService(repo)
    app.dependency_overrides[get_items_service] = lambda: service
    return app


@pytest.fixture
def setup():
    repo = InMemoryItemsRepository(branches={BRANCH_A: ORG_A, BRANCH_B: ORG_B})
    with TestClient(make_app(repo)) as client:
        yield client, repo


def post(client, key="key-1", **changes):
    return client.post(ITEMS, json={**PAYLOAD, **changes}, headers={"Idempotency-Key": key})


def principal(client, org=ORG_A, role="SALES_STAFF"):
    client.app.dependency_overrides[get_principal] = lambda: ItemsPrincipal(org, role)


def problem(response, status, code):
    assert response.status_code == status, response.text
    assert response.headers["content-type"] == "application/problem+json"
    assert response.headers["cache-control"] == "no-store"
    body = response.json()
    assert set(body) == {"type", "title", "status", "detail", "error_code"}
    assert body["status"] == status
    assert body["error_code"] == code
    assert body["type"].startswith("https://aurum.lk/errors/")


@pytest.mark.parametrize("tier,role", [
    ("TIER_1_DIGITAL", "SALES_STAFF"), ("TIER_2_LASER", "MANAGER"),
])
def test_registration_triple_binding_audit_and_weight_serialization(setup, tier, role):
    client, repo = setup
    principal(client, role=role)
    result = post(client, tier_type=tier)
    assert result.status_code == 201, result.text
    data = result.json()
    assert set(data) == REG_KEYS
    assert data["asset_uuid"].startswith("AU-")
    assert len(data["asset_uuid"]) == 9
    assert data["physical_code_token"].startswith("AUR-BLIND-")
    assert len(data["physical_code_token"]) == len("AUR-BLIND-") + 32
    assert PAYLOAD["stock_sku"] not in data["physical_code_token"]
    assert data["issuer_org_id"] == ORG_A
    assert data["issuer_branch_id"] == str(BRANCH_A)
    assert data["status"] == "IN_STOCK"
    assert data["tier_type"] == tier
    events = repo.audit_events()
    assert len(events) == 1
    assert events[0].asset_uuid == data["asset_uuid"]
    assert events[0].event_type == "REGISTERED"
    assert len(events[0].current_hash) == 64
    assert events[0].previous_hash is None
    stock = client.get(SHOP).json()
    assert stock["kpi"] == {
        "in_stock_count": 1, "handovers_accepted_today": 0, "pending_buyer_count": 0,
    }
    item = stock["items"][0]
    assert set(item) == BLIND_KEYS
    assert item["asset_uuid"] == data["asset_uuid"]
    assert item["stock_sku"] == data["stock_sku"]
    assert item["gross_weight_g"] == "15.000"
    assert item["net_gold_weight_g"] == "12.450"


@pytest.mark.parametrize("gross,net", [
    ("15.000", "15.001"), ("15.000", "0.000"), ("15.000", "-0.001"),
    ("0.000", "0.001"), ("-1.000", "0.001"),
])
def test_invalid_weight_range(setup, gross, net):
    client, repo = setup
    problem(post(client, gross_weight_g=gross, net_gold_weight_g=net), 422, "INVALID_WEIGHT_RANGE")
    assert repo.audit_events() == ()
    assert client.get(SHOP).json()["items"] == []


@pytest.mark.parametrize("bad", ["15.0", "15.0000", "15", 15, 15.0, "1e1", "NaN", "Infinity", "15.000 "])
def test_strict_weight_string(setup, bad):
    client, repo = setup
    problem(post(client, gross_weight_g=bad), 422, "INVALID_REQUEST")
    assert repo.audit_events() == ()


def test_equal_gross_and_net_allowed(setup):
    client, _ = setup
    assert post(client, net_gold_weight_g="15.000").status_code == 201
    request = RegistrationRequest.model_validate(PAYLOAD)
    assert isinstance(request.net_gold_weight_g, Decimal)


def test_duplicate_sku_scoped_by_org(setup):
    client, repo = setup
    first = post(client)
    assert first.status_code == 201
    problem(post(client, "different-key"), 409, "DUPLICATE_SKU")
    principal(client, ORG_B)
    second = post(client, issuer_branch_id=str(BRANCH_B))
    assert second.status_code == 201
    assert second.json()["asset_uuid"] != first.json()["asset_uuid"]
    assert second.json()["physical_code_token"] != first.json()["physical_code_token"]
    assert len(repo.audit_events()) == 2
    assert [i["asset_uuid"] for i in client.get(SHOP).json()["items"]] == [second.json()["asset_uuid"]]
    principal(client)
    assert [i["asset_uuid"] for i in client.get(SHOP).json()["items"]] == [first.json()["asset_uuid"]]


def test_idempotency_replays_original_response(setup):
    client, repo = setup
    first = post(client)
    retry = post(client)
    assert first.status_code == retry.status_code == 201
    assert first.content == retry.content
    assert len(repo.audit_events()) == 1
    assert len(client.get(SHOP).json()["items"]) == 1
    problem(post(client, category="Ring"), 409, "IDEMPOTENCY_KEY_REUSED")


@pytest.mark.parametrize("key", [None, "", "   "])
def test_key_required(setup, key):
    client, repo = setup
    headers = {} if key is None else {"Idempotency-Key": key}
    problem(client.post(ITEMS, json=PAYLOAD, headers=headers), 422, "INVALID_REQUEST")
    assert repo.audit_events() == ()


def test_concurrent_retry_is_atomic(setup):
    client, repo = setup
    app = client.app

    def request(_):
        with TestClient(app) as worker:
            r = post(worker, "concurrent")
            return r.status_code, r.content

    with ThreadPoolExecutor(max_workers=8) as pool:
        responses = list(pool.map(request, range(12)))
    assert all(code == 201 for code, _ in responses)
    assert len({body for _, body in responses}) == 1
    assert len(repo.audit_events()) == 1
    assert client.get(SHOP).json()["kpi"]["in_stock_count"] == 1


def test_concurrent_different_keys_same_sku(setup):
    client, repo = setup

    def request(key):
        with TestClient(client.app) as worker:
            return post(worker, key).status_code

    with ThreadPoolExecutor(max_workers=8) as pool:
        codes = list(pool.map(request, [f"key-{i}" for i in range(8)]))
    assert codes.count(201) == 1
    assert codes.count(409) == 7
    assert len(repo.audit_events()) == 1


@pytest.mark.parametrize("role", ["CUSTOMER", "ADMIN", "OTHER"])
def test_wrong_roles_blocked(setup, role):
    client, repo = setup
    principal(client, role=role)
    problem(post(client), 403, "ACCESS_DENIED")
    problem(client.get(SHOP), 403, "ACCESS_DENIED")
    assert repo.audit_events() == ()


def test_no_real_auth_or_repository_fails_closed():
    app = FastAPI()
    app.include_router(router)
    with TestClient(app) as client:
        problem(client.get(SHOP, headers={"X-Role": "MANAGER", "X-Org-ID": ORG_A}),
                401, "AUTHENTICATION_REQUIRED")
        assert client.get(SHOP).headers["www-authenticate"] == "Bearer"
        principal(client)
        problem(client.get(SHOP), 503, "ITEMS_UNAVAILABLE")


def test_foreign_branch_and_forged_org_rejected(setup):
    client, repo = setup
    problem(post(client, issuer_branch_id=str(BRANCH_B)), 403, "ACCESS_DENIED")
    problem(post(client, org_id=ORG_B), 422, "INVALID_REQUEST")
    assert repo.audit_events() == ()


def test_shop_filter_pagination_and_exact_blind_fields(setup):
    client, _ = setup
    for i in range(3):
        assert post(client, f"a-{i}", stock_sku=f"SKU-{i}").status_code == 201
    principal(client, ORG_B)
    assert post(client, "b", issuer_branch_id=str(BRANCH_B), stock_sku="FOREIGN").status_code == 201
    principal(client)
    response = client.get(SHOP, params={"status": "IN_STOCK", "limit": 1, "offset": 1, "org_id": ORG_B},
                          headers={"X-Org-ID": ORG_B})
    assert response.status_code == 200
    data = response.json()
    assert data["kpi"]["in_stock_count"] == 3
    assert len(data["items"]) == 1
    assert set(data["items"][0]) == BLIND_KEYS
    assert "FOREIGN" not in response.text
    assert "studio_photo_path" not in response.text
    assert client.get(SHOP, params={"status": "ACTIVE_OWNED"}).json()["items"] == []
    assert client.get(SHOP, params={"offset": 10}).json()["items"] == []
    assert len(client.get(SHOP).json()["items"]) == 3
    problem(client.get(SHOP, params={"limit": 0}), 422, "INVALID_REQUEST")
    problem(client.get(SHOP, params={"offset": -1}), 422, "INVALID_REQUEST")
    problem(client.get(SHOP, params={"status": "SOLD"}), 422, "INVALID_REQUEST")


def test_openapi_only_contract_routes(setup):
    client, _ = setup
    paths = client.get("/openapi.json").json()["paths"]
    assert set(paths) == {ITEMS, SHOP}
    params = paths[ITEMS]["post"]["parameters"]
    assert any(p["name"] == "Idempotency-Key" and p["required"] for p in params)
    assert "application/problem+json" in paths[ITEMS]["post"]["responses"]["422"]["content"]
    assert "application/problem+json" in paths[SHOP]["get"]["responses"]["403"]["content"]


@pytest.mark.parametrize("status,code", [(401, "AUTHENTICATION_REQUIRED"), (403, "ACCESS_DENIED")])
def test_shared_auth_http_exception_is_problem_json(setup, status, code):
    client, _ = setup

    def shared_auth():
        raise HTTPException(status, "private downstream diagnostic",
                            headers={"WWW-Authenticate": "Bearer"} if status == 401 else None)

    client.app.dependency_overrides[get_principal] = shared_auth
    response = client.get(SHOP)
    problem(response, status, code)
    assert "private downstream diagnostic" not in response.text
    if status == 401:
        assert response.headers["www-authenticate"] == "Bearer"


def test_stored_weights_canonicalized_without_silent_rounding(setup):
    client, _ = setup
    assert post(client).status_code == 201
    item = client.get(SHOP).json()["items"][0]
    valid = BlindStockItem.model_validate({**item, "gross_weight_g": Decimal("15")})
    assert valid.model_dump(mode="json")["gross_weight_g"] == "15.000"
    with pytest.raises(ValidationError):
        BlindStockItem.model_validate({**item, "gross_weight_g": Decimal("15.0001")})
