# Forecast Wars macOS App - Smoke Test Checklist

## Backend Connections

### Hermes WebSocket
- [ ] Enter `ws://localhost:8080` in Hermes URL field
- [ ] Click "Test Connections" button
- [ ] Verify green indicator appears for Hermes
- [ ] Verify "Connected" shows in dashboard HERMES status

### Supabase
- [ ] Enter Supabase URL (e.g., `https://yourproject.supabase.co`)
- [ ] Enter Supabase Anon Key
- [ ] Click "Test Connections"
- [ ] Verify green indicators for both URL and Key
- [ ] Verify debates load in Live Debate Feed

### Ollama (Local AI)
- [ ] Enable "Enable Local Models" toggle
- [ ] Verify `http://127.0.0.1:11434` shown in Ollama URL
- [ ] Select preferred model from dropdown
- [ ] Ensure Ollama is running locally (`ollama serve`)
- [ ] Verify green indicator on test

## AI Provider API Keys

### OpenAI
- [ ] Enable OpenAI toggle
- [ ] Enter API key starting with `sk-...`
- [ ] Click "Test Connection" button
- [ ] Verify green checkmark appears
- [ ] Verify key saved to UserDefaults

### Anthropic Claude
- [ ] Enable Anthropic toggle
- [ ] Enter API key starting with `sk-ant-...`
- [ ] Click "Test Connection"
- [ ] Verify green checkmark appears

### Google Gemini
- [ ] Enable Google toggle
- [ ] Enter API key starting with `AIza...`
- [ ] Click "Test Connection"
- [ ] Verify green checkmark appears

### Groq
- [ ] Enable Groq toggle
- [ ] Enter API key starting with `gsk_...`
- [ ] Click "Test Connection"
- [ ] Verify green checkmark appears

### Mistral AI
- [ ] Enable Mistral toggle
- [ ] Enter API key
- [ ] Click "Test Connection"
- [ ] Verify green checkmark appears

### Cohere
- [ ] Enable Cohere toggle
- [ ] Enter API key
- [ ] Click "Test Connection"
- [ ] Verify green checkmark appears

## Model Routing Priority

- [ ] Verify routing priority list shows 3+ providers
- [ ] Click up arrow to reorder providers
- [ ] Click down arrow to reorder providers
- [ ] Verify "Enable Cloud Fallback" toggle works
- [ ] Verify settings persist after restart

## Dashboard Interactive Elements

### Top Bar
- [ ] Click Search bar - should activate text input
- [ ] Type search query and press Enter
- [ ] Verify search event appears in Recent Events
- [ ] Click System Health card - should show detail
- [ ] Click Active Agents card - should navigate to Agents
- [ ] Click Debates Live card - should navigate to Debates
- [ ] Click Tasks Running card - should show tasks overview

### Sidebar Navigation
- [ ] Click Constellation - should stay on dashboard
- [ ] Click Debates - should navigate/show Debates view
- [ ] Click Agents - should navigate/show Agents view
- [ ] Click Memory - should navigate/show Memory view
- [ ] Click Missions - should navigate/show Missions view
- [ ] Click Vault - should navigate/show Vault view
- [ ] Click Analytics - should navigate/show Analytics view
- [ ] Click Settings - should navigate/show Settings view
- [ ] Verify active tab highlighting works

### Constellation Map
- [ ] Verify map renders with 6 clusters
- [ ] Verify HERMES core pulses with animation
- [ ] Verify connection beams animate
- [ ] Verify offline mode shows orange core when disconnected

### Live Debate Feed
- [ ] Click agent face (left) - should show agent detail
- [ ] Click agent face (right) - should show agent detail
- [ ] Hover over agent faces - should scale up
- [ ] Click "Enter Debate Arena" button
- [ ] Click "View All" - should show all debates
- [ ] Verify debate cards render with correct data

### Agent Communications
- [ ] Click any message row - should show conversation
- [ ] Verify messages update every 3 seconds
- [ ] Verify new messages appear at top

### Bottom Panel

#### Active Tasks
- [ ] Click any task row - should show task detail
- [ ] Verify progress bars animate
- [ ] Verify tasks update every 3 seconds
- [ ] Click "View All" - should show all tasks

#### System Activity
- [ ] Verify ActivityWave animates
- [ ] Verify metrics update every 5 seconds
- [ ] Click "View All" - should show system activity

#### Recent Events
- [ ] Click any event row - should show event detail
- [ ] Click "View All" - should show all events

## Admin Controls

- [ ] Toggle "Auto-approve Agent Actions"
- [ ] Toggle "Enable Detailed Logging"
- [ ] Change "Max Tokens Per Debate" value
- [ ] Click "Save Settings" button
- [ ] Verify success message appears in Recent Events

## Data Persistence

- [ ] Change all settings
- [ ] Click Save Settings
- [ ] Quit app
- [ ] Reopen app
- [ ] Verify all settings persisted

## Offline Mode

- [ ] Disconnect from all backends
- [ ] Verify orange "OFFLINE MODE" banner appears
- [ ] Verify demo data continues to work
- [ ] Verify UI remains responsive
- [ ] Reconnect backends
- [ ] Verify banner disappears

## Visual Feedback

- [ ] Hover over all buttons - should highlight
- [ ] Hover over sidebar items - should highlight
- [ ] Hover over agent faces - should glow/scale
- [ ] Hover over task rows - should highlight
- [ ] Hover over event rows - should highlight
- [ ] Verify all click actions logged to console

## Performance

- [ ] App launches within 3 seconds
- [ ] Animations run at 60fps
- [ ] No UI freezes during data updates
- [ ] Smooth scrolling in all views

## Error Handling

- [ ] Enter invalid Hermes URL - verify red indicator
- [ ] Enter invalid Supabase URL - verify red indicator
- [ ] Enter invalid API key - verify error message
- [ ] Test connection with no internet - verify graceful failure
- [ ] Verify all errors logged to console

## Expected Console Output Examples

```
Searching for: AGI
Viewed System Health details
Navigating to Agents view
Entering debate arena: debate-001
Viewed message from Athena
Viewed All Tasks
Settings saved successfully
```

## Test Complete ✅

When all items checked, the app is fully operational with:
- All 6 cloud AI providers configured
- Local Ollama integration ready
- Backend connections established
- Full dashboard interactivity
- Data persistence working
- Offline mode functional
- All animations and hover effects active
