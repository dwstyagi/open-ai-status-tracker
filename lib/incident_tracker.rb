# frozen_string_literal: true

require 'time'

module StatusTracker
  # Tracks seen feed entries by ID + updated timestamp.
  # Detects both new incidents and updates to existing ones.
  class IncidentTracker
    IncidentEvent = Struct.new(:title, :status, :components, :timestamp, keyword_init: true)

    def initialize
      # { entry_id => last_seen_updated_timestamp }
      @seen = {}
    end

    # Takes array of feed entry hashes, returns array of IncidentEvent for new/changed items.
    def process(entries)
      events = []

      entries.each do |entry|
        process_entry(entry, events)
      end

      events
    end

    private

    def process_entry(entry, events)
      id = entry[:id]
      updated = entry[:updated]
      return if @seen[id] && @seen[id] == updated.to_s

      status, components = parse_content(entry[:content])
      events << create_incident_event(entry, status, components, updated)
      @seen[id] = updated.to_s
    end

    def create_incident_event(entry, status, components, updated)
      IncidentEvent.new(
        title: entry[:title],
        status: status,
        components: components,
        timestamp: updated.is_a?(Time) ? updated : Time.parse(updated.to_s)
      )
    end

    # Extracts status and component names from the HTML content.
    # Content format: "<b>Status: Resolved</b><br/>...<li>Chat Completions (Operational)</li>..."
    def parse_content(html)
      return ['Unknown', []] unless html

      # Extract status
      status = if html =~ %r{<b>Status:\s*(.+?)</b>}
                 Regexp.last_match(1).strip
               else
                 'Unknown'
               end

      # Extract component names from <li> tags
      components = html.scan(%r{<li>(.+?)</li>}).flatten

      [status, components]
    end
  end
end
