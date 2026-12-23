"""Retailer HTTP boundary; shared verified principal/storage integration pending."""
from dataclasses import dataclass
from typing import Annotated

from fastapi import APIRouter, Depends, Header, HTTPException, Query, Request, Response
from fastapi.exceptions import RequestValidationError, ResponseValidationError
from fastapi.responses import JSONResponse
from fastapi.routing import APIRoute

from app.repositories.items_repository import (
    BranchAccessDenied, DuplicateSKU, IdempotencyConflict, IdentityAllocationError,
)
from app.schemas.items import (
    ItemStatus, RegistrationRequest, RegistrationResponse, ShopStockResponse,
)
from app.services.items_service import InvalidWeightRange, ItemsService


@dataclass(frozen=True)
class ItemsPrincipal:
    org_id: str
    role: str


def get_principal() -> ItemsPrincipal | None:
    """Override with shared verified auth dependency; never trust client headers."""
    return None


class Problem(Exception):
    def __init__(self, status: int, code: str, title: str, detail: str, headers=None):
        self.status, self.code, self.title, self.detail = status, code, title, detail
        self.headers = headers or {}


def require_retailer(
    principal: Annotated[ItemsPrincipal | None, Depends(get_principal)],
) -> str:
    if principal is None:
        raise Problem(401, "AUTHENTICATION_REQUIRED", "Authentication required",
                      "Sign in to access this resource.", {"WWW-Authenticate": "Bearer"})
    if principal.role not in {"SALES_STAFF", "MANAGER"} or not principal.org_id.strip():
        raise Problem(403, "ACCESS_DENIED", "Access denied", "Retailer access required.")
    return principal.org_id


def get_items_service() -> ItemsService:
    """Fail closed until the application supplies its transactional repository."""
    raise Problem(503, "ITEMS_UNAVAILABLE", "Items unavailable", "Item storage is unavailable.")


def _problem_response(problem: Problem) -> JSONResponse:
    return JSONResponse(
        status_code=problem.status,
        media_type="application/problem+json",
        headers={**problem.headers, "Cache-Control": "no-store"},
        content={
            "type": "https://aurum.lk/errors/" + problem.code.lower().replace("_", "-"),
            "title": problem.title,
            "status": problem.status,
            "detail": problem.detail,
            "error_code": problem.code,
        },
    )


class _ItemsRoute(APIRoute):
    def get_route_handler(self):
        handle = super().get_route_handler()

        async def protected(request: Request) -> Response:
            try:
                response = await handle(request)
            except Problem as problem:
                return _problem_response(problem)
            except HTTPException as exc:
                # Shared auth/storage dependencies may use ordinary FastAPI
                # HTTPException. Preserve the route's problem contract without
                # exposing arbitrary downstream exception detail.
                codes = {
                    401: ("AUTHENTICATION_REQUIRED", "Authentication required"),
                    403: ("ACCESS_DENIED", "Access denied"),
                    404: ("NOT_FOUND", "Resource not found"),
                    409: ("CONFLICT", "Conflict"),
                    422: ("INVALID_REQUEST", "Invalid request"),
                    503: ("ITEMS_UNAVAILABLE", "Items unavailable"),
                }
                code, title = codes.get(exc.status_code, ("REQUEST_FAILED", "Request failed"))
                headers = {name: value for name, value in (exc.headers or {}).items()
                           if name.lower() in {"www-authenticate", "retry-after"}}
                return _problem_response(Problem(
                    exc.status_code, code, title, title + ".", headers,
                ))
            except RequestValidationError:
                return _problem_response(Problem(
                    422, "INVALID_REQUEST", "Invalid request",
                    "Check required fields, query parameters, idempotency key and weight format.",
                ))
            except ResponseValidationError:
                return _problem_response(Problem(
                    500, "INVALID_RESPONSE", "Invalid response", "Invalid items response.",
                ))
            response.headers["Cache-Control"] = "no-store"
            return response

        return protected


_PROBLEM_SCHEMA = {
    "type": "object",
    "required": ["type", "title", "status", "detail", "error_code"],
    "properties": {
        "type": {"type": "string", "format": "uri"},
        "title": {"type": "string"},
        "status": {"type": "integer"},
        "detail": {"type": "string"},
        "error_code": {"type": "string"},
    },
}


def _error_docs(*statuses: int) -> dict:
    names = {
        401: "Authentication required", 403: "Access denied",
        409: "Conflict", 422: "Invalid request", 500: "Server error", 503: "Unavailable",
    }
    return {
        status: {"description": names[status], "content": {
            "application/problem+json": {"schema": _PROBLEM_SCHEMA}
        }}
        for status in statuses
    }


router = APIRouter(prefix="/api/v1/items", tags=["Retailer items"], route_class=_ItemsRoute)
Retailer = Annotated[str, Depends(require_retailer)]
Service = Annotated[ItemsService, Depends(get_items_service)]
IdempotencyKey = Annotated[str, Header(alias="Idempotency-Key", min_length=1, max_length=255, pattern=r"\S")]


@router.post("", response_model=RegistrationResponse, status_code=201,
             responses=_error_docs(401, 403, 409, 422, 500, 503))
def register_item(request: RegistrationRequest, org_id: Retailer, service: Service,
                  idempotency_key: IdempotencyKey) -> RegistrationResponse:
    try:
        return service.register(org_id=org_id, idempotency_key=idempotency_key, request=request)
    except InvalidWeightRange:
        raise Problem(422, "INVALID_WEIGHT_RANGE", "Invalid weight range",
                      "Net gold weight must be positive and must not exceed gross weight.") from None
    except DuplicateSKU:
        raise Problem(409, "DUPLICATE_SKU", "Duplicate stock SKU",
                      "Stock SKU already exists in this organisation.") from None
    except IdempotencyConflict:
        raise Problem(409, "IDEMPOTENCY_KEY_REUSED", "Idempotency key reused",
                      "Use a new key for a different registration request.") from None
    except BranchAccessDenied:
        raise Problem(403, "ACCESS_DENIED", "Access denied", "Branch access denied.") from None
    except IdentityAllocationError:
        raise Problem(503, "IDENTIFIER_UNAVAILABLE", "Identifier unavailable",
                      "Could not allocate an item identifier. Retry with the same key.") from None


@router.get("/shop", response_model=ShopStockResponse,
            responses=_error_docs(401, 403, 422, 500, 503))
def shop_inventory(
    org_id: Retailer, service: Service, status: ItemStatus | None = None,
    limit: Annotated[int, Query(ge=1)] = 50,
    offset: Annotated[int, Query(ge=0)] = 0,
) -> ShopStockResponse:
    return service.list_shop(org_id=org_id, status=status, limit=limit, offset=offset)
