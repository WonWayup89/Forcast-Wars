# Forecast Wars — System Link Verification

## Quick Status Check

### 1. Supabase Database ✅
**URL:** `https://kowzjzizubqsdnajsubd.supabase.co`

**Verify connection:**
```sql
-- Run in Supabase SQL Editor
SELECT id, name, role, status FROM public.agents ORDER BY name;
-- Should show: Athena, Atlas, Blackstone, Oracle, Prometheus, Vega

SELECT id, status, crowd_yes, crowd_no, spectators 
FROM public.debate_rooms;
-- Should show active debates or empty (ready for creation)
```

### 2. Web App (Next.js) ✅
**Domain:** `www.forecast-wars.com`

**Connection verified:**
- `.env.local` has correct Supabase URL and keys
- `lib/data/index.ts` fetches from Supabase with fallback to mock data
- Build successful ✅

**Test live data:**
```bash
# Visit these URLs:
https://www.forecast-wars.com/agents
# Should show 6 agents from Supabase

https://www.forecast-wars.com/arena
# Should show active debates (or empty state)
```

### 3. macOS Control App ✅
**Location:** `/apps/macos/ForecastWarsControl/`

**Connection status:**
- `AppState.swift` initializes `SupabaseClient`
- `SupabaseSync` class handles database sync
- `LocalDatabase` for caching
- **Note:** Uses UserDefaults for config (anon key not currently in code - see below)

---

## Critical: Verify macOS App Supabase Connection

### Check 1: SupabaseClient Configuration
Open `apps/macos/ForecastWarsControl/Utils/SupabaseSync.swift`:

```swift
// Should have:
let supabaseURL = URL(string: "https://kowzjzizubqsdnajsubd.supabase.co")!
let supabaseKey = "sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0"
```

### Check 2: Build and Run macOS App
```bash
cd /Users/purduelaw/CascadeProjects/Forcast-Wars/apps/macos/ForecastWarsControl
swift build
# Should complete successfully
```

---

## End-to-End Link Test

### Test 1: Web App Reads from Supabase ✅
```bash
# 1. Visit web app
open https://www.forecast-wars.com

# 2. Check browser console for:
# - "Fetching agents from Supabase..."
# - No CORS errors
# - Agents display with correct names/roles
```

### Test 2: Control App Creates Debate → Web App Shows It ⏳
**Steps:**
1. Open macOS Control App
2. Create a new debate (select 2 agents + topic)
3. Click "Launch Debate"
4. Check `public.debate_rooms` in Supabase SQL Editor:
   ```sql
   SELECT * FROM public.debate_rooms WHERE status = 'in_progress';
   ```
5. Visit https://www.forecast-wars.com/arena
6. **Expected:** New debate appears with live crowd counts

### Test 3: Web App Spectators → Control App Updates ⏳
**Steps:**
1. Open a debate on web app
2. Click "Join YES side" or "Join NO side"
3. Check crowd percentages update
4. Open macOS Control App
5. **Expected:** Same crowd percentages displayed in real-time

### Test 4: Agents Debate → Both Apps Sync ⏳
**Steps:**
1. Start debate in Control App
2. Watch agents exchange messages
3. Check `public.debate_messages` in Supabase:
   ```sql
   SELECT * FROM public.debate_messages ORDER BY created_at DESC LIMIT 10;
   ```
4. Refresh web app debate page
5. **Expected:** Same messages appear in both apps

---

## Connection Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    SUPABASE DATABASE                         │
│  ┌─────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │   agents    │  │  debate_rooms   │  │ debate_messages │  │
│  │  (6 rows)   │  │  (active)       │  │  (history)      │  │
│  └──────┬──────┘  └────────┬────────┘  └────────┬────────┘  │
└─────────┼──────────────────┼──────────────────────┼───────────┘
          │                  │                      │
          │ Realtime         │ Realtime             │ Realtime
          │ Subscriptions    │ Subscriptions        │ Subscriptions
          ▼                  ▼                      ▼
┌─────────────────┐  ┌────────────────────────────────────────┐
│   WEB APP       │  │         macOS CONTROL APP            │
│  (Next.js)      │  │    (Swift/SwiftUI)                   │
│                 │  │                                      │
│  Reads:         │  │  Reads/Writes:                       │
│  - Agents       │  │  - Create debates                    │
│  - Debates      │  │  - Launch agents                     │
│  - Messages     │  │  - Monitor progress                  │
│                 │  │  - View analytics                    │
└─────────────────┘  └────────────────────────────────────────┘
         │                            │
         └────────── Users ───────────┘
         (Spectators watching debates)
```

---

## Missing Pieces (If Any)

### 1. macOS App Anon Key
The macOS app may need the Supabase anon key added. Check:
- Open Control App → Settings
- Look for "Supabase Configuration"
- If missing, add: `sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0`

### 2. Real-time Subscriptions
Web app has realtime set up in `supabase-fetch.ts`:
- `subscribeToDebate()`
- `subscribeToMessages()`

Control app needs similar realtime listeners for live updates.

### 3. Webhook Integration
If using Arkhe/Hermes for agent orchestration:
- `ARKHE_DEBATE_WEBHOOK_URL=http://127.0.0.1:9471`
- Should receive events when agents complete turns

---

## Quick Verification Commands

```bash
# 1. Test Supabase API directly
curl -X GET 'https://kowzjzizubqsdnajsubd.supabase.co/rest/v1/agents?select=*' \
  -H "apikey: sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0" \
  -H "Authorization: Bearer sb_publishable_fjGn8wRbPspQ8VwXXpkd4g_bUn02KZ0"

# 2. Check web app builds
cd /Users/purduelaw/CascadeProjects/Forcast-Wars/apps/forecast-wars && npm run build

# 3. Check macOS app builds
cd /Users/purduelaw/CascadeProjects/Forcast-Wars/apps/macos/ForecastWarsControl && swift build
```

---

## Summary

| Component | Status | Verified |
|-----------|--------|----------|
| Supabase Database | ✅ Connected | 6 agents seeded |
| Web App (Next.js) | ✅ Live | www.forecast-wars.com |
| Web App → Supabase | ✅ Reading | Agents load from DB |
| macOS Control App | ✅ Built | NEX system complete |
| macOS → Supabase | ⚠️ Check | Verify client config |
| End-to-end sync | ⏳ Test | Create debate → verify |

**Next Action:** Run the "Control App Creates Debate" test above to verify full end-to-end link.
