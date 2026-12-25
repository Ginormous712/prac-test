import logging

import pymssql
from fastapi import FastAPI, Request, status
from fastapi.responses import JSONResponse

from app.routes import api1, api2, token

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
logger = logging.getLogger(__name__)

app = FastAPI(title="Захищений API")
app.include_router(token.router)
app.include_router(api1.router)
app.include_router(api2.router)


@app.exception_handler(pymssql.Error)
def handle_database_error(request: Request, error: pymssql.Error) -> JSONResponse:
    logger.error("Database error: %s %s: %s", request.method, request.url.path, error)
    return JSONResponse({"detail": "Сервіс тимчасово недоступний"}, status.HTTP_503_SERVICE_UNAVAILABLE)
