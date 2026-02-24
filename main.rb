# frozen_string_literal: true

#
# OpenAI Status Tracker
#
# Tracks incidents from https://status.openai.com using the official
# Atom feed at /feed.atom (listed under "Subscribe to Updates").
#
# Each feed entry has a unique ID and an `updated` timestamp. On each
# poll we compare against previously seen entries — only new incidents
# or updated existing ones trigger console output.
#
# Usage:
#   ruby main.rb
#

require_relative 'lib/statuspage_client'
require_relative 'lib/incident_tracker'

FEED_URL = 'https://status.openai.com/feed.atom'
POLL_INTERVAL = 30

client  = StatusTracker::FeedClient.new(feed_url: FEED_URL)
tracker = StatusTracker::IncidentTracker.new

puts "OpenAI Status Tracker started (polling every #{POLL_INTERVAL}s)"
puts "Feed: #{FEED_URL}"
puts 'Press Ctrl+C to stop'
puts

# Seed initial state so existing incidents don't trigger alerts
entries = client.fetch_entries
if entries
  tracker.process(entries)
  puts "Loaded #{entries.size} existing incidents"
else
  puts 'Could not fetch initial state - will retry on next poll'
end
puts "Watching for new incidents...\n\n"

# Main loop
begin
  loop do
    sleep(POLL_INTERVAL)

    entries = client.fetch_entries
    next unless entries

    events = tracker.process(entries)
    next if events.empty?

    events.each do |event|
      time = event.timestamp.strftime('%Y-%m-%d %H:%M:%S')
      components = event.components&.join(', ')
      product = components && !components.empty? ? components : event.title

      puts "[#{time}] Product: OpenAI API - #{product}"
      puts "         Status: #{event.status}"
      puts
    end
  end
rescue Interrupt
  puts "\nStopped."
end
