/**
 * ZUTClass — 中原工学院 易校园电费极简中转代理 (Cloudflare Worker)
 *
 * 作用：
 * - 普通同学在 App 中只需填入本 Worker 地址，即可免抓包、免开易校园摇一摇广告，
 *   在线选择「龙湖校区北苑 / 南苑 / 中原校区 → 楼栋(照明/空调) → 楼层 → 房间」一键查电费。
 * - 维护者只需在 Cloudflare Secret 中配置一个中工账号的 `SHIRO_JID`
 *   （查询房间余额接口不涉及扣费/支付，单个凭证可查全校任意宿舍）。
 *
 * 环境变量 / Secrets（wrangler secret put）:
 * - SHIRO_JID   : 必填，易校园 Cookie 中的 shiroJID
 * - EC_PLATFORM : 可选，默认 DING_TALK_H5
 * - ADMIN_KEY   : 可选，若配置则支持通过 POST /admin/token 在线热更新 SHIRO_JID（需配合 KV）
 */

const EC_BASE = 'https://application.xiaofubao.com/app/electric';

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  'Content-Type': 'application/json; charset=utf-8',
};

function jsonResponse(data, status = 200, cacheSeconds = 0) {
  const headers = { ...CORS_HEADERS };
  if (cacheSeconds > 0) {
    headers['Cache-Control'] = `public, max-age=${cacheSeconds}`;
  }
  return new Response(JSON.stringify(data), { status, headers });
}

async function getToken(env) {
  if (env.ZUT_KV) {
    const kvToken = await env.ZUT_KV.get('SHIRO_JID');
    if (kvToken && kvToken.trim()) return kvToken.trim();
  }
  return (env.SHIRO_JID || '').trim();
}

async function callECampus(env, endpoint, params) {
  const shiroJID = await getToken(env);
  if (!shiroJID) {
    return {
      ok: false,
      statusCode: 233,
      message: '中转服务尚未配置 SHIRO_JID，请联系维护者在 Cloudflare Secrets 中设置',
    };
  }

  const payload = { ...params };
  const platform = (env.EC_PLATFORM || '').trim();
  if (platform) {
    payload.platform = platform;
  }
  const form = new URLSearchParams(payload);

  let resp;
  try {
    resp = await fetch(`${EC_BASE}/${endpoint}`, {
      method: 'POST',
      headers: {
        Cookie: `shiroJID=${shiroJID}`,
        'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8',
        'X-Requested-With': 'XMLHttpRequest',
        Accept: 'application/json, text/plain, */*',
      },
      body: form.toString(),
    });
  } catch (err) {
    return {
      ok: false,
      statusCode: 502,
      message: `中转服务连接易校园失败：${String(err)}`,
    };
  }

  const rawText = (await resp.text()).trim();
  let parsed;
  try {
    parsed = JSON.parse(rawText);
  } catch (_) {
    return {
      ok: false,
      statusCode: 598,
      message: rawText.includes('容器不存在')
        ? '易校园授权容器不可用（容器不存在），需维护者更新 SHIRO_JID'
        : `易校园返回非 JSON（HTTP ${resp.status}），可能登录态已过期`,
    };
  }

  if (parsed && parsed.success === true) {
    return { ok: true, raw: parsed };
  }

  const code = Number(parsed?.statusCode || 0);
  const msg = String(parsed?.message || '').trim();
  if (code === 233 || code === 204 || msg.includes('登录') || msg.includes('失效') || msg.includes('过期')) {
    return {
      ok: false,
      statusCode: code || 233,
      message: `中转服务的易校园登录态（shiroJID）已过期或平台参数不匹配（${msg || code}），请联系维护者更新`,
    };
  }
  return {
    ok: false,
    statusCode: code || resp.status,
    message: msg || '易校园接口暂时繁忙，请稍后再试',
  };
}

export default {
  async fetch(request, env, ctx) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    const path = url.pathname.replace(/\/+$/, '') || '/';

    // 1. Health & school verification
    if (path === '/' || path === '/health') {
      const token = await getToken(env);
      if (!token) {
        return jsonResponse({ ok: false, configured: false, message: '未配置 SHIRO_JID' }, 200);
      }
      const res = await callECampus(env, 'getCoutomConfig', { customType: '1' });
      if (!res.ok) return jsonResponse(res, 200);
      return jsonResponse({
        ok: true,
        configured: true,
        schoolCode: res.raw?.data?.schoolCode || '',
        schoolName: res.raw?.data?.schoolName || '中原工学院',
      });
    }

    // 2. Optional admin endpoint to hot-update shiroJID (requires ZUT_KV + ADMIN_KEY)
    if (path === '/admin/token' && request.method === 'POST') {
      const adminKey = (env.ADMIN_KEY || '').trim();
      const auth = (request.headers.get('Authorization') || '').replace(/^Bearer\s+/i, '').trim();
      if (!adminKey || auth !== adminKey) {
        return jsonResponse({ ok: false, message: '未授权' }, 401);
      }
      if (!env.ZUT_KV) {
        return jsonResponse({ ok: false, message: '未绑定 ZUT_KV，请直接用 wrangler secret put SHIRO_JID 更新' }, 400);
      }
      const body = await request.json().catch(() => ({}));
      const nextToken = String(body.shiroJID || '').trim();
      if (!nextToken) return jsonResponse({ ok: false, message: '缺少 shiroJID' }, 400);
      await env.ZUT_KV.put('SHIRO_JID', nextToken);
      return jsonResponse({ ok: true, message: 'SHIRO_JID 已热更新成功' });
    }

    // 3. Cached hierarchy lookups (areas / buildings / floors / rooms)
    const cacheablePaths = new Set(['/api/areas', '/api/buildings', '/api/floors', '/api/rooms']);
    if (cacheablePaths.has(path) && request.method === 'GET') {
      const cache = caches.default;
      const cached = await cache.match(request);
      if (cached) return cached;

      let res;
      if (path === '/api/areas') {
        const reqType = url.searchParams.get('type');
        // 中原工学院在易校园使用 type=3（常工/水电综合应用）或不传 type 返回龙湖/中原全部校区
        const areaParams = reqType && reqType !== '1' ? { type: reqType } : { type: '3' };
        res = await callECampus(env, 'queryArea', areaParams);
        if (res.ok && (!res.raw.rows || res.raw.rows.length === 0)) {
          res = await callECampus(env, 'queryArea', {});
        }
        if (res.ok) {
          const rows = (res.raw.rows || []).map((r) => ({
            code: String(r.id || r.areaId || ''),
            name: String(r.areaName || r.name || r.id || ''),
          }));
          const out = jsonResponse({ ok: true, rows }, 200, 1800);
          ctx.waitUntil(cache.put(request, out.clone()));
          return out;
        }
        return jsonResponse(res, 200);
      }

      if (path === '/api/buildings') {
        const areaId = url.searchParams.get('areaId') || '';
        if (!areaId) return jsonResponse({ ok: false, message: '缺少参数 areaId' }, 400);
        res = await callECampus(env, 'queryBuilding', { areaId });
        if (res.ok) {
          const rows = (res.raw.rows || []).map((r) => ({
            code: String(r.buildingCode || r.id || ''),
            name: String(r.buildingName || r.name || r.buildingCode || ''),
          }));
          const out = jsonResponse({ ok: true, rows }, 200, 1800);
          ctx.waitUntil(cache.put(request, out.clone()));
          return out;
        }
        return jsonResponse(res, 200);
      }

      if (path === '/api/floors') {
        const areaId = url.searchParams.get('areaId') || '';
        const buildingCode = url.searchParams.get('buildingCode') || '';
        if (!areaId || !buildingCode) {
          return jsonResponse({ ok: false, message: '缺少参数 areaId 或 buildingCode' }, 400);
        }
        res = await callECampus(env, 'queryFloor', { areaId, buildingCode });
        if (res.ok) {
          const rows = (res.raw.rows || []).map((r) => ({
            code: String(r.floorCode || r.id || ''),
            name: String(r.floorName || r.name || r.floorCode || ''),
          }));
          const out = jsonResponse({ ok: true, rows }, 200, 1800);
          ctx.waitUntil(cache.put(request, out.clone()));
          return out;
        }
        return jsonResponse(res, 200);
      }

      if (path === '/api/rooms') {
        const areaId = url.searchParams.get('areaId') || '';
        const buildingCode = url.searchParams.get('buildingCode') || '';
        const floorCode = url.searchParams.get('floorCode') || '';
        if (!areaId || !buildingCode || !floorCode) {
          return jsonResponse({ ok: false, message: '缺少楼层查询参数' }, 400);
        }
        res = await callECampus(env, 'queryRoom', { areaId, buildingCode, floorCode });
        if (res.ok) {
          const rows = (res.raw.rows || []).map((r) => ({
            code: String(r.roomCode || r.id || ''),
            name: String(r.displayRoomName || r.roomName || r.roomAlias || r.roomCode || ''),
          }));
          const out = jsonResponse({ ok: true, rows }, 200, 1800);
          ctx.waitUntil(cache.put(request, out.clone()));
          return out;
        }
        return jsonResponse(res, 200);
      }
    }

    // 4. Real-time room electricity balance (never cached)
    // 中原工学院采用 ISIMS 水电接口（queryISIMSRoomSurplus），若返回 203 则回退 queryRoomSurplus
    if (path === '/api/surplus' && request.method === 'GET') {
      const areaId = url.searchParams.get('areaId') || '';
      const buildingCode = url.searchParams.get('buildingCode') || '';
      const floorCode = url.searchParams.get('floorCode') || '';
      const roomCode = url.searchParams.get('roomCode') || '';
      if (!areaId || !buildingCode || !floorCode || !roomCode) {
        return jsonResponse({ ok: false, message: '缺少房间查询参数（areaId/buildingCode/floorCode/roomCode）' }, 400);
      }
      const reqParams = { areaId, buildingCode, floorCode, roomCode };
      let res = await callECampus(env, 'queryISIMSRoomSurplus', reqParams);
      if (!res.ok && res.statusCode === 203) {
        res = await callECampus(env, 'queryRoomSurplus', reqParams);
      }
      if (!res.ok) return jsonResponse(res, 200);

      const raw = res.raw || {};
      const d = raw.data && typeof raw.data === 'object' ? raw.data : {};
      const rows = Array.isArray(raw.rows) ? raw.rows : (Array.isArray(d.surplusList) ? d.surplusList : (Array.isArray(d.rows) ? d.rows : []));
      const firstRow = rows.length > 0 && typeof rows[0] === 'object' ? rows[0] : {};
      const surplus = d.surplus ?? firstRow.surplus ?? d.leftDegree ?? firstRow.leftDegree ?? d.quantity ?? firstRow.quantity ?? null;
      const amount = d.amount ?? firstRow.amount ?? d.balance ?? firstRow.balance ?? d.oddfare ?? firstRow.oddfare ?? null;
      return jsonResponse({
        ok: true,
        surplus,
        amount,
        roomName: d.displayRoomName || d.roomName || firstRow.displayRoomName || firstRow.roomName || '',
        rawData: d,
        rawRows: rows,
      });
    }

    return jsonResponse({ ok: false, message: '接口路径不存在' }, 404);
  },
};
