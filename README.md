# OpenAI Status Tracker

A Ruby script that automatically tracks and logs service updates from the [OpenAI Status Page](https://status.openai.com/). Whenever there's a new incident, outage, or degradation update, it detects the change and prints the affected product/service and the latest status message to the console.

## Prerequisites

- Ruby >= 3.0

No external gems required — uses only Ruby stdlib (`net/http`, `rss`).

## Setup & Run

```bash
git clone https://github.com/dwstyagi/open-ai-status-tracker.git
cd openai-status-tracker
ruby main.rb
```

## Project Structure

```
├── main.rb                      # Entry point — seeds state, runs poll loop, prints output
├── lib/
│   ├── statuspage_client.rb     # Fetches and parses the Atom feed from status.openai.com
│   └── incident_tracker.rb      # Diffs feed entries in memory to detect new/updated incidents
├── Gemfile
└── README.md
```

## How It Works

### Data Source

Uses the official **Atom feed** at [`https://status.openai.com/feed.atom`](https://status.openai.com/feed.atom), which is the same feed listed under "Subscribe to Updates → RSS" on the status page. This is the intended subscription mechanism provided by OpenAI's status page (powered by incident.io).

### Change Detection

Each Atom feed entry has a unique `id` and an `updated` timestamp. The `IncidentTracker` maintains an in-memory map of `{ entry_id => last_seen_updated_timestamp }`.

On each poll cycle:

1. **New entry ID** → new incident detected → print to console
2. **Known ID but newer `updated` timestamp** → incident was updated → print to console
3. **Known ID, same timestamp** → no change → skip

On startup, all existing entries are loaded silently (seeded) so that only *subsequent* changes trigger output.

### Scaling to 100+ Status Pages

The approach scales naturally because:

- The Atom feed is a lightweight XML payload (~5-10KB) compared to the full incidents JSON API
- Change detection is O(n) in-memory hash lookup per entry — no database or persistence needed
- Adding more status pages is just adding more `FeedClient` instances with different feed URLs
- Each feed can be polled in its own thread for concurrent monitoring

## Sample Output

```
OpenAI Status Tracker started (polling every 30s)
Feed: https://status.openai.com/feed.atom
Press Ctrl+C to stop

Loaded 20 existing incidents
Watching for new incidents...

[2025-12-25 09:41:27] Product: OpenAI API - GPTs (Degraded Performance), Conversations (Partial Outage)
         Status: Investigating

[2025-12-25 10:12:00] Product: OpenAI API - GPTs (Operational), Conversations (Operational)
         Status: Resolved
```

## Configuration

The poll interval and feed URL can be changed in `main.rb`:

```ruby
FEED_URL      = "https://status.openai.com/feed.atom"
POLL_INTERVAL = 30 # seconds
```