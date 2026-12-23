#!/usr/bin/env python3
"""
ZUTClass — 中原工学院 易校园电费极简中转服务（零依赖 Python 3 版）

用法：
  SHIRO_JID="你的shiroJID" python3 proxy_server.py
  默认监听 0.0.0.0:8787（可用 PORT=8787 调整）
"""
import json
import os
import ssl
import time
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

EC_BASE = "https://application.xiaofubao.com/app/electric"
SHIRO_JID = os.environ.get("SHIRO_JID", "").strip()
EC_PLATFORM = os.environ.get("EC_PLATFORM", "").strip()
PORT = int(os.environ.get("PORT", "8787"))

_CACHE = {}
_CACHE_TTL = 1800  # 30 minutes for campus/building/floor/room lists
_SSL_CTX = ssl.create_default_context()


def call_ecampus(endpoint: str, params: dict) -> dict:
    if not SHIRO_JID:
        return {
            "ok": False,
            "statusCode": 233,
            "message": "中转服务尚未设置 SHIRO_JID 环境变量",
        }
    payload = dict(params)
    if EC_PLATFORM:
        payload["platform"] = EC_PLATFORM
    body = urllib.parse.urlencode(payload).encode("utf-8")
    req = urllib.request.Request(
        f"{EC_BASE}/{endpoint}",
        data=body,
        method="POST",
        headers={
            "Cookie": f"shiroJID={SHIRO_JID}",
            "Content-Type": "application/x-www-form-urlencoded;charset=UTF-8",
            "X-Requested-With": "XMLHttpRequest",
            "Accept": "application/json, text/plain, */*",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=12, context=_SSL_CTX) as resp:
            raw = resp.read().decode("utf-8", errors="replace").strip()
            http_status = resp.status
    except Exception as exc:
        return {"ok": False, "statusCode": 502, "message": f"连接易校园失败：{exc}"}

    try:
        parsed = json.loads(raw)
    except Exception:
        msg = (
            "易校园授权容器不可用（容器不存在），需更新 SHIRO_JID"
            if "容器不存在" in raw
            else f"易校园返回非 JSON（HTTP {http_status}），可能登录态已过期"
        )
        return {"ok": False, "statusCode": 598, "message": msg}

    if isinstance(parsed, dict) and parsed.get("success") is True:
        return {"ok": True, "raw": parsed}

    code = int(parsed.get("statusCode") or 0) if isinstance(parsed, dict) else 0
    msg = str(parsed.get("message") or "").strip() if isinstance(parsed, dict) else ""
    if code == 233 or any(k in msg for k in ("登录", "失效", "过期")):
        return {
            "ok": False,
            "statusCode": 233,
            "message": "中转服务的易校园登录态（shiroJID）已过期，请维护者更新",
        }
    return {"ok": False, "statusCode": code or http_status, "message": msg or "易校园接口繁忙，请稍后再试"}


def get_cached(key: str):
    item = _CACHE.get(key)
    if not item:
        return None
    val, ts = item
    if time.time() - ts > _CACHE_TTL:
        _CACHE.pop(key, None)
        return None
    return val


class RelayHandler(BaseHTTPRequestHandler):
    def _send_json(self, obj: dict, status: int = 200):
        payload = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.end_headers()

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        qs = {k: v[0] for k, v in urllib.parse.parse_qs(parsed.query).items()}

        if path in ("/", "/health"):
            res = call_ecampus("getCoutomConfig", {"customType": "1"})
            if not res["ok"]:
                return self._send_json(res)
            data = res["raw"].get("data") or {}
            return self._send_json({
                "ok": True,
                "configured": True,
                "schoolCode": data.get("schoolCode", ""),
                "schoolName": data.get("schoolName", "中原工学院"),
            })

        if path == "/api/areas":
            t = qs.get("type", "3")
            if t == "1":
                t = "3"
            ck = f"areas:{t}"
            hit = get_cached(ck)
            if hit:
                return self._send_json(hit)
            res = call_ecampus("queryArea", {"type": t} if t else {})
            if res["ok"] and not (res["raw"].get("rows") or []):
                res = call_ecampus("queryArea", {})
            if not res["ok"]:
                return self._send_json(res)
            out = {
                "ok": True,
                "rows": [
                    {"code": str(r.get("id") or r.get("areaId") or ""), "name": str(r.get("areaName") or r.get("name") or "")}
                    for r in (res["raw"].get("rows") or [])
                ],
            }
            _CACHE[ck] = (out, time.time())
            return self._send_json(out)

        if path == "/api/buildings":
            area_id = qs.get("areaId", "")
            if not area_id:
                return self._send_json({"ok": False, "message": "缺少 areaId"}, 400)
            ck = f"bld:{area_id}"
            hit = get_cached(ck)
            if hit:
                return self._send_json(hit)
            res = call_ecampus("queryBuilding", {"areaId": area_id})
            if not res["ok"]:
                return self._send_json(res)
            out = {
                "ok": True,
                "rows": [
                    {"code": str(r.get("buildingCode") or r.get("id") or ""), "name": str(r.get("buildingName") or r.get("name") or "")}
                    for r in (res["raw"].get("rows") or [])
                ],
            }
            _CACHE[ck] = (out, time.time())
            return self._send_json(out)

        if path == "/api/floors":
            area_id, bld = qs.get("areaId", ""), qs.get("buildingCode", "")
            if not area_id or not bld:
                return self._send_json({"ok": False, "message": "缺少 areaId 或 buildingCode"}, 400)
            ck = f"flr:{area_id}:{bld}"
            hit = get_cached(ck)
            if hit:
                return self._send_json(hit)
            res = call_ecampus("queryFloor", {"areaId": area_id, "buildingCode": bld})
            if not res["ok"]:
                return self._send_json(res)
            out = {
                "ok": True,
                "rows": [
                    {"code": str(r.get("floorCode") or r.get("id") or ""), "name": str(r.get("floorName") or r.get("name") or "")}
                    for r in (res["raw"].get("rows") or [])
                ],
            }
            _CACHE[ck] = (out, time.time())
            return self._send_json(out)

        if path == "/api/rooms":
            area_id, bld, flr = qs.get("areaId", ""), qs.get("buildingCode", ""), qs.get("floorCode", "")
            if not area_id or not bld or not flr:
                return self._send_json({"ok": False, "message": "缺少楼层查询参数"}, 400)
            ck = f"rm:{area_id}:{bld}:{flr}"
            hit = get_cached(ck)
            if hit:
                return self._send_json(hit)
            res = call_ecampus("queryRoom", {"areaId": area_id, "buildingCode": bld, "floorCode": flr})
            if not res["ok"]:
                return self._send_json(res)
            out = {
                "ok": True,
                "rows": [
                    {
                        "code": str(r.get("roomCode") or r.get("id") or ""),
                        "name": str(r.get("displayRoomName") or r.get("roomName") or r.get("roomAlias") or ""),
                    }
                    for r in (res["raw"].get("rows") or [])
                ],
            }
            _CACHE[ck] = (out, time.time())
            return self._send_json(out)

        if path == "/api/surplus":
            area_id = qs.get("areaId", "")
            bld = qs.get("buildingCode", "")
            flr = qs.get("floorCode", "")
            rm = qs.get("roomCode", "")
            if not all((area_id, bld, flr, rm)):
                return self._send_json({"ok": False, "message": "缺少房间查询参数"}, 400)
            req_params = {"areaId": area_id, "buildingCode": bld, "floorCode": flr, "roomCode": rm}
            res = call_ecampus("queryISIMSRoomSurplus", req_params)
            if not res["ok"] and res.get("statusCode") == 203:
                res = call_ecampus("queryRoomSurplus", req_params)
            if not res["ok"]:
                return self._send_json(res)
            raw = res["raw"] or {}
            d = raw.get("data") or {}
            rows = raw.get("rows") or d.get("surplusList") or d.get("rows") or []
            first = rows[0] if rows and isinstance(rows[0], dict) else {}
            return self._send_json({
                "ok": True,
                "surplus": d.get("surplus") if d.get("surplus") is not None else first.get("surplus"),
                "amount": d.get("amount") if d.get("amount") is not None else first.get("amount"),
                "roomName": d.get("displayRoomName") or d.get("roomName") or first.get("displayRoomName") or first.get("roomName") or "",
            })

        return self._send_json({"ok": False, "message": "接口路径不存在"}, 404)


if __name__ == "__main__":
    print(f"ZUT Electricity Relay listening on http://0.0.0.0:{PORT}")
    ThreadingHTTPServer(("0.0.0.0", PORT), RelayHandler).serve_forever()
