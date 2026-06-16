# DNS Configuration for forecast-wars.com

## Current Status
✅ www.forecast-wars.com - LIVE
⏳ forecast-wars.com (root) - Needs DNS

## Add This DNS Record

At your domain registrar (GoDaddy, Namecheap, Cloudflare, etc.), add:

```
Type    Name    Value               TTL
─────────────────────────────────────────
A       @       76.76.21.21         600
AAAA    @       ::0                 600
```

## Vercel Dashboard (if not done)

1. https://vercel.com/dashboard
2. Select Forecast Wars project
3. Settings → Domains
4. Add: `forecast-wars.com`
5. Add: `www.forecast-wars.com` (if not present)

## After DNS Propagation

Both URLs will work:
- https://forecast-wars.com ← Root domain
- https://www.forecast-wars.com ← Redirects to root

## Verify

```bash
# Test root domain
dig forecast-wars.com +short
# Should return: 76.76.21.21

# Test with www
dig www.forecast-wars.com +short
# Should return: cname.vercel-dns.com
```
