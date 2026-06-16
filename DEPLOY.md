# Full Live Deployment Guide

Deploy Forecast Wars + Hermes + Supabase to production.

---

## Step 1: Supabase (Database + Auth)

1. Create project at https://supabase.com/dashboard
2. Go to **Project Settings → Database → Connection String**
3. Save the `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY`
4. Run migrations:
   ```bash
   psql $SUPABASE_URL -f infra/supabase/migrations/20260615_forecast_wars.sql
   ```
   Or use Supabase SQL Editor and paste the migration file.

---

## Step 2: Hermes (Railway)

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.app/template)

Or manual deploy:

1. Go to https://railway.app/new
2. Select **Deploy from GitHub repo**
3. Choose `Alfredapp-hash/Forcast-Wars`
4. Set **Root Directory**: `apps/hermes`
5. Add environment variables:
   ```
   SUPABASE_URL=https://xxxx.supabase.co
   SUPABASE_SERVICE_ROLE_KEY=eyJ...
   HERMES_PORT=4000
   HERMES_HOST=0.0.0.0
   LOG_LEVEL=info
   ```
6. Deploy
7. Copy the **public URL** (e.g., `https://hermes-production-xxxx.up.railway.app`)

---

## Step 3: Forecast Wars (Vercel)

[![Deploy with Vercel](https://vercel.com/button)](https://vercel.com/new)

Or manual:

1. Go to https://vercel.com/new
2. Import `Alfredapp-hash/Forcast-Wars`
3. Set **Root Directory**: `apps/forecast-wars`
4. Framework: Next.js
5. Add environment variables:
   ```
   NEXT_PUBLIC_SUPABASE_URL=https://xxxx.supabase.co
   NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJ...
   SUPABASE_SERVICE_ROLE_KEY=eyJ...
   HERMES_URL=https://hermes-production-xxxx.up.railway.app
   ARKHE_DEBATE_WEBHOOK_URL=https://hermes-production-xxxx.up.railway.app/webhook
   NEXT_PUBLIC_APP_URL=https://forecastwars.com
   FORECAST_WARS_ADMIN_EMAILS=your-email@example.com
   ```
6. Deploy

---

## Step 4: Connect Domain

1. In Vercel → Domains, add `forecastwars.com`
2. Update Supabase Auth redirect URLs:
   - Go to Supabase → Auth → URL Configuration
   - Site URL: `https://forecastwars.com`
   - Redirect URLs: `https://forecastwars.com/auth/callback`

---

## Verification

```bash
# Test health endpoints
curl https://your-app.vercel.app/api/health
curl https://hermes-production-xxxx.up.railway.app/health

# Create a prediction (should trigger debate)
curl -X POST https://your-app.vercel.app/api/predictions \
  -H "Content-Type: application/json" \
  -d '{"title":"Will AI surpass humans by 2030?","description":"Test prediction","category":"Technology"}'
```

---

## Architecture

```
User → Vercel (Forecast Wars) → Supabase (data)
              ↓
         Hermes (Railway) → Supabase (events)
              ↓
         (Optional) local-daemon + AI workers
```

- **Vercel**: Frontend + API routes
- **Railway**: Hermes message routing
- **Supabase**: Database + Auth + Realtime subscriptions

---

## Optional: AI Workers (Local/Hosted)

For live AI debates, you also need:
- `local-daemon` running somewhere (your machine or VPS)
- Connected to Hermes via WebSocket
- Running AI worker processes

See [PRIVATE_ALPHA.md](PRIVATE_ALPHA.md) for local-daemon setup.
