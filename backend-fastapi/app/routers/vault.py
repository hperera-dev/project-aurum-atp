"""Customer vault HTTP boundary. Shared auth and storage are pending integration."""

from dataclasses import dataclass
from http import HTTPStatus
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, Response
from fastapi.exceptions import RequestValidationError, ResponseValidationError
from fastapi.routing import APIRoute
from fastapi.responses import JSONResponse
from pydantic import BaseModel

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


class VaultProblem(BaseModel):
    type: str
    title: str
    status: int
    detail: str
    error_code: str


_MEDIA = "application/problem+json"
# Only fixed messages reach the client. Never include a path, submitted value or exception.
_ERRORS = {
    400: ("invalid-request", "Invalid vault request"),
    401: ("authentication-required", "Authentication required"),
    403: ("access-denied", "Customer access required"),
    404: ("item-not-found", "Jewellery item not found"),
    409: ("unsupported-valuation", "Vault valuation unsupported"),
    422: ("invalid-request", "Invalid vault request"),
    500: ("invalid-response", "Invalid vault response"),
    503: ("unavailable", "Vault service unavailable"),
}


def _problem(status: int, *, missing_rates: bool = False) -> JSONResponse:
    slug, detail = _ERRORS[status]
    if missing_rates:
        slug, detail = "rates-unavailable", "Gold reference rates unavailable"
    problem = VaultProblem(
        type=f"https://aurum.lk/errors/vault/{slug}",
        title=HTTPStatus(status).phrase,
        status=status,
        detail=detail,
        error_code="VAULT_" + slug.upper().replace("-", "_"),
    )
    headers = {"Cache-Control": "no-store"}
    if status == 401:
        headers["WWW-Authenticate"] = "Bearer"
    return JSONResponse(problem.model_dump(), status_code=status, media_type=_MEDIA, headers=headers)


def _responses(*statuses: int) -> dict:
    return {
        status: {
            "description": HTTPStatus(status).phrase,
            "content": {_MEDIA: {"schema": VaultProblem.model_json_schema()}},
        }
        for status in statuses
    }


class _VaultRoute(APIRoute):
    """Keep validation inputs (including notes) out of errors for these routes only."""

    def get_route_handler(self):
        handle = super().get_route_handler()

        async def protected(request: Request) -> Response:
            try:
                response = await handle(request)
            except RequestValidationError:
                return _problem(422)
            except ResponseValidationError:
                return _problem(500)
            except ReferenceRateError:
                return _problem(503, missing_rates=True)
            except UnsupportedValuationError:
                return _problem(409)
            except HTTPException as exc:
                if exc.status_code not in _ERRORS:
                    raise
                return _problem(exc.status_code)
            response.headers["Cache-Control"] = "no-store"
            return response

        return protected


router = APIRouter(
    prefix="/api/v1/vault", tags=["Customer vault"], route_class=_VaultRoute,
    responses=_responses(401, 403, 422, 500, 503),
)
Customer = Annotated[str, Depends(require_customer)]
Service = Annotated[VaultService, Depends(get_vault_service)]


@router.get("/items", response_model=VaultResponse, responses=_responses(409))
def get_vault(
    customer_id: Customer,
    service: Service,
    provenance_type: JewelleryProvenance | None = None,
) -> VaultResponse:
    return service.get_vault(customer_id=customer_id, provenance_type=provenance_type)


@router.patch("/items/{asset_uuid}/notes", response_model=PrivateNoteUpdateResponse,
              responses=_responses(400, 404))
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
