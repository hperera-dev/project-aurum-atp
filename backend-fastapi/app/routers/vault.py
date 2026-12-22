"""Customer vault HTTP boundary. Shared auth and storage are pending integration."""

from dataclasses import dataclass
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, Response
from fastapi.exceptions import RequestValidationError, ResponseValidationError
from fastapi.routing import APIRoute

from app.schemas.vault import (
    JewelleryProvenance,
    PrivateNoteUpdateRequest,
    PrivateNoteUpdateResponse,
    VaultResponse,
)
from app.services.vault_service import (
    ReferenceRateError,
    UnsupportedValuationError,
    VaultService,
)


@dataclass(frozen=True)
class VaultPrincipal:
    customer_id: str
    role: str


def get_principal() -> VaultPrincipal | None:
    """Replace with the shared verified identity dependency when available."""
    return None


def require_customer(principal: Annotated[VaultPrincipal | None, Depends(get_principal)]) -> str:
    if principal is None or not principal.customer_id.strip():
        raise HTTPException(401, "Authentication required", headers={"WWW-Authenticate": "Bearer"})
    if principal.role != "CUSTOMER":
        raise HTTPException(403, "Customer access required")
    return principal.customer_id


def get_vault_service() -> VaultService:
    """No fallback storage or rates in production."""
    raise HTTPException(503, "Vault service unavailable")


class _VaultRoute(APIRoute):
    """Keep validation inputs (including notes) out of errors for these routes only."""

    def get_route_handler(self):
        handle = super().get_route_handler()

        async def protected(request: Request) -> Response:
            try:
                response = await handle(request)
            except RequestValidationError:
                raise HTTPException(422, "Invalid vault request") from None
            except ResponseValidationError:
                raise HTTPException(500, "Invalid vault response") from None
            response.headers["Cache-Control"] = "no-store"
            return response

        return protected


router = APIRouter(prefix="/api/v1/vault", tags=["Customer vault"], route_class=_VaultRoute)
Customer = Annotated[str, Depends(require_customer)]
Service = Annotated[VaultService, Depends(get_vault_service)]


@router.get("/items", response_model=VaultResponse)
def get_vault(
    customer_id: Customer,
    service: Service,
    provenance_type: JewelleryProvenance | None = None,
) -> VaultResponse:
    try:
        return service.get_vault(customer_id=customer_id, provenance_type=provenance_type)
    except ReferenceRateError:
        raise HTTPException(503, "Gold reference rates unavailable") from None
    except UnsupportedValuationError:
        # Provisional: the current vault state cannot be valued under existing rules.
        raise HTTPException(409, "Vault valuation unsupported") from None


@router.patch("/items/{asset_uuid}/notes", response_model=PrivateNoteUpdateResponse)
def update_private_note(
    asset_uuid: str,
    request: PrivateNoteUpdateRequest,
    customer_id: Customer,
    service: Service,
) -> PrivateNoteUpdateResponse:
    updated = service.update_private_note(
        customer_id=customer_id, asset_uuid=asset_uuid, request=request
    )
    if updated is None:
        raise HTTPException(404, "Jewellery item not found")
    return updated
