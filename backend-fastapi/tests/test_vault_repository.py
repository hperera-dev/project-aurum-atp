from datetime import UTC, datetime, timedelta

import pytest

from app.repositories.vault_repository import VaultRepository
from app.schemas.vault import JewelleryItemResponse, JewelleryProvenance, JewelleryStatus

from .in_memory_vault import InMemoryVaultRepository


def make_item(
    asset: str,
    retailer: str,
    note: str | None,
    provenance: JewelleryProvenance = JewelleryProvenance.RETAILER_VERIFIED,
) -> JewelleryItemResponse:
    return JewelleryItemResponse.model_validate({
        "asset_uuid": asset,
        "issuer_org_name": retailer,
        "issuer_branch_name": "Example Harbour",
        "stock_sku": f"TEST-{asset}",
        "provenance_type": provenance,
        "category": "Ring",
        "fineness": 916,
        "gross_weight_g": "5.000",
        "net_gold_weight_g": "4.800",
        "status": JewelleryStatus.ACTIVE_OWNED,
        "private_note": note,
        "studio_photo_url": None,
    })


@pytest.fixture
def repo() -> VaultRepository:
    return InMemoryVaultRepository([
        ("alpha", make_item("A1", "Test Gold", "First gift")),
        ("alpha", make_item("A2", "Test Silver", None, JewelleryProvenance.OWNER_REPORTED)),
        ("beta", make_item("B1", "Test Gold", "Beta only")),
    ])


def test_multiple_retailers_scoped_to_customer(repo):
    items = repo.list_items(customer_id="alpha")
    assert {(i.asset_uuid, i.issuer_org_name) for i in items} == {
        ("A1", "Test Gold"), ("A2", "Test Silver")
    }
    assert [i.asset_uuid for i in repo.list_items(customer_id="beta")] == ["B1"]


def test_empty_vault(repo):
    assert repo.list_items(customer_id="empty") == []


@pytest.mark.parametrize("provenance, expected", [
    (JewelleryProvenance.RETAILER_VERIFIED, "A1"),
    (JewelleryProvenance.OWNER_REPORTED, "A2"),
])
def test_provenance_filter_preserves_customer_scope(repo, provenance, expected):
    items = repo.list_items(customer_id="alpha", provenance_type=provenance)
    assert [i.asset_uuid for i in items] == [expected]


def test_owned_item_excludes_owner_identity(repo):
    item = repo.get_item(customer_id="alpha", asset_uuid="A1")
    assert item.asset_uuid == "A1"
    assert item.private_note == "First gift"
    assert "alpha" not in item.model_dump_json()


@pytest.mark.parametrize("note", ["Updated gift", "", None])
def test_update_persists_for_one_asset_only(repo, note):
    before = datetime.now(UTC)
    saved = repo.update_private_note(customer_id="alpha", asset_uuid="A1", private_note=note)
    assert saved.asset_uuid == "A1"
    assert saved.private_note == note
    assert saved.updated_at.utcoffset() == timedelta(0)
    assert before <= saved.updated_at <= datetime.now(UTC)
    assert repo.get_item(customer_id="alpha", asset_uuid="A1").private_note == note
    assert {i.asset_uuid: i.private_note for i in repo.list_items(customer_id="alpha")} == {
        "A1": note, "A2": None
    }
    assert repo.get_item(customer_id="beta", asset_uuid="B1").private_note == "Beta only"


@pytest.mark.parametrize("asset", ["B1", "unknown"])
def test_non_owned_and_missing_assets_are_indistinguishable(repo, asset):
    before = repo.list_items(customer_id="beta")
    assert repo.get_item(customer_id="alpha", asset_uuid=asset) is None
    assert repo.update_private_note(
        customer_id="alpha", asset_uuid=asset, private_note="Wrong owner"
    ) is None
    assert repo.list_items(customer_id="beta") == before
    assert len(repo.list_items(customer_id="alpha")) == 2


@pytest.mark.parametrize("identity", [None, "", "   "])
def test_customer_identity_required(repo, identity):
    with pytest.raises(ValueError):
        repo.list_items(customer_id=identity)
    with pytest.raises(ValueError):
        repo.get_item(customer_id=identity, asset_uuid="A1")
    with pytest.raises(ValueError):
        repo.update_private_note(customer_id=identity, asset_uuid="A1", private_note="Draft")


def test_reads_and_update_receipts_are_detached(repo):
    saved = repo.update_private_note(customer_id="alpha", asset_uuid="A2", private_note="Saved")
    saved.private_note = "Modified receipt"
    item = repo.get_item(customer_id="alpha", asset_uuid="A2")
    assert item.private_note == "Saved"
    item.private_note = "Modified item"
    items = repo.list_items(customer_id="alpha")
    for entry in items:
        entry.private_note = "Modified list"
    items.clear()
    assert repo.get_item(customer_id="alpha", asset_uuid="A2").private_note == "Saved"
    assert len(repo.list_items(customer_id="alpha")) == 2


def test_seed_and_sessions_are_independent():
    seed = make_item("X", "Example Gold", "Original")
    first = InMemoryVaultRepository([("alpha", seed)])
    second = InMemoryVaultRepository([("alpha", seed)])
    seed.private_note = "Changed seed"
    first.update_private_note(customer_id="alpha", asset_uuid="X", private_note="First only")
    assert second.get_item(customer_id="alpha", asset_uuid="X").private_note == "Original"
