# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'rss'
require 'time'

module StatusTracker
  # Fetches the OpenAI status page Atom feed.
  # The feed is the officially provided subscription mechanism
  # (listed under 'Subscribe to Updates' on status.openai.com).
  #
  # Each entry contains: title, id, updated timestamp, and
  # HTML content with status + affected components.
  class FeedClient
    def initialize(feed_url:)
      @feed_url = feed_url
    end

    # Returns parsed Atom feed entries as an array of hashes, or nil on failure.
    def fetch_entries
      response = make_http_request
      return nil unless response

      feed = parse_rss_feed(response.body)
      return nil unless feed

      map_entries_to_hashes(feed.entries)
    rescue StandardError => e
      warn "[ERROR] #{e.message}"
      nil
    end

    private

    def make_http_request
      uri = build_uri
      http = build_http_client(uri)
      request = build_http_request(uri)

      http.request(request)
    end

    def build_uri
      URI(@feed_url)
    end

    def build_http_client(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.open_timeout = 10
      http.read_timeout = 10
      http
    end

    def build_http_request(uri)
      request = Net::HTTP::Get.new(uri)
      request['Accept'] = 'application/atom+xml'
      request['User-Agent'] = 'StatusTracker-Ruby/1.0'
      request
    end

    def parse_rss_feed(body)
      feed = RSS::Parser.parse(body, false)
      return nil unless feed

      feed
    end

    def map_entries_to_hashes(entries)
      entries.map { |entry| map_entry_to_hash(entry) }
    end

    def map_entry_to_hash(entry)
      {
        id: entry.id&.content,
        title: entry.title&.content,
        updated: entry.updated&.content,
        content: entry.content&.content || entry.summary&.content
      }
    end
  end
end
