"""PitStop Render entry point. Run uvicorn render_app:app with one worker.
Set FIREBASE_PROJECT_ID and comma-separated PITSTOP_ALLOWED_UIDS on Render.
Until configured, only GET /health is available. Flutter sends a Firebase
ID token as Authorization: Bearer <token>. Local main.py stays unchanged.
"""
import asyncio
import os
import re
import time
from collections import deque

import httpx
import jwt
from cryptography import x509
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from main import app as backend

app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
PROJECT = os.getenv("FIREBASE_PROJECT_ID", "").strip()
USERS = {u.strip() for u in os.getenv("PITSTOP_ALLOWED_UIDS", "").split(",") if u.strip()}
CERTS = "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com"
keys = {}
expires = 0
retry_after = 0
lock = asyncio.Lock()
history = {}
routes = {"/chat", "/warning", "/bill", "/workshops", "/local-repairs"}

async def signing_key(kid):
    global keys, expires, retry_after
    async with lock:
        now = time.monotonic()
        if now >= expires:
            if now < retry_after:
                raise RuntimeError("Retry later")
            retry_after = now + 10
            async with httpx.AsyncClient(timeout=6) as client:
                response = await client.get(CERTS)
            response.raise_for_status()
            age = re.search(r'max-age=(\d+)', response.headers.get("cache-control", ""))
            keys = {k: x509.load_pem_x509_certificate(v.encode()).public_key()
                    for k, v in response.json().items()}
            expires = now + (int(age[1]) if age else 300)
        return keys.get(kid)

def error(status):
    return JSONResponse({"detail": {401:"Sign in again", 403:"Access denied",
        429:"Please wait a minute", 503:"Authentication unavailable"}[status]}, status_code=status)

@app.middleware("http")
async def protect(request: Request, call_next):
    if request.method == "GET" and request.url.path == "/health":
        return JSONResponse({"status":"ok","auth_configured":bool(PROJECT and USERS),
                             "key_configured":bool(os.getenv("GEMINI_API_KEY","").strip())})
    if request.method != "POST" or request.url.path not in routes:
        return error(403)
    if not PROJECT or not USERS:
        return error(503)
    scheme, _, token = request.headers.get("authorization","").partition(" ")
    if scheme.lower() != "bearer" or not token or len(token)>8192:
        return error(401)
    try:
        header = jwt.get_unverified_header(token)
        kid = header.get("kid")
        if header.get("alg") != "RS256" or not isinstance(kid, str) or not kid:
            return error(401)
        key = await signing_key(kid)
        if key is None:
            return error(401)
        claims = jwt.decode(token, key, algorithms=["RS256"], audience=PROJECT,
            issuer="https://securetoken.google.com/"+PROJECT,
            options={"require":["iat","exp","auth_time","sub"],"strict_aud":True})
        if type(claims["auth_time"]) is not int or claims["auth_time"] > time.time():
            return error(401)
    except (jwt.InvalidTokenError, ValueError, TypeError, OverflowError):
        return error(401)
    except (httpx.HTTPError, RuntimeError, AttributeError):
        return error(503)
    uid = claims["sub"]
    if not isinstance(uid,str) or uid not in USERS:
        return error(403)
    now = time.monotonic()
    recent = history.setdefault(uid,deque())
    while recent and now-recent[0] >= 60:
        recent.popleft()
    if len(recent)>=10:
        return error(429)
    recent.append(now)
    # Adapt to the old backend header only after verification.
    request.scope["headers"] = [(k,v) for k,v in request.scope["headers"]
        if k.lower() not in (b"authorization", b"x-pitstop")] + [(b"x-pitstop", b"local")]
    return await call_next(request)

app.mount("/",backend)
