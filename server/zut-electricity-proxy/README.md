# 中原工学院 易校园电费极简中转服务（方案三）

部署这个极简中转服务后，**全校同学在「中工课表」App 里填入中转服务地址，就可以完全免抓包、免看易校园摇一摇广告，直接选择「校区 → 楼栋(照明/空调) → 楼层 → 房间」一键查实时电费！**

> 原理：易校园 `application.xiaofubao.com/app/electric/*` 房间余额查询接口**不涉及扣费/支付**，只需要维护者保管 **1 个中工账号的 `shiroJID`** 存在服务端环境变量里，即可代理查询全校任意宿舍（龙湖校区南苑 / 龙湖校区北苑 / 中原校区）。

---

## 方式一：Cloudflare Workers 免费部署（推荐，每天 10 万次免费）

1. 在电脑终端进入本目录：
   ```bash
   cd server/zut-electricity-proxy
   npx wrangler login
   ```
2. 把你抓到的 1 个中工易校园 `shiroJID` 存进加密 Secret（不会泄露进代码仓库）：
   ```bash
   npx wrangler secret put SHIRO_JID
   ```
3. 一键上线：
   ```bash
   npx wrangler deploy
   ```
4. 部署完成后终端会给出类似 `https://zut-electricity-proxy.<你的子域>.workers.dev` 的地址。
5. 把该地址填进「中工课表 App → 校园 → 宿舍电量 → 宿舍设置 → 中工电费中转服务地址」，点 **「测试连接」** 看到「中原工学院」后，直接点 **「在线选房」** 即可（如 `龙湖校区北苑 → 北苑7号楼B照明 → 北苑7#-B5层照明 → 北苑7#-B512照明`）！

> 如果以后 `shiroJID` 过期了，只需要重新运行一次 `npx wrangler secret put SHIRO_JID` 粘贴新的即可，全校同学的 App 无需重新配置！

---

## 方式二：任意电脑 / 云服务器 / NAS 零依赖运行（Python 3）

```bash
cd server/zut-electricity-proxy
export SHIRO_JID="粘贴你的shiroJID"
python3 proxy_server.py
```
Windows PowerShell：
```powershell
cd server\zut-electricity-proxy
$env:SHIRO_JID="粘贴你的shiroJID"
python proxy_server.py
```
服务默认监听 `http://0.0.0.0:8787`，配合域名 HTTPS 反代（或局域网 IP）填入 App 即可使用。
