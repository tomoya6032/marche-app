ENV["RAILS_ENV"] ||= "test"
require_relative "../../config/environment"
require "minitest/autorun"
require "minitest/mock"
require "active_support/testing/time_helpers"

class PrefectureCacheTest < Minitest::Test
  include ActiveSupport::Testing::TimeHelpers

  def teardown
    travel_back
  end

  def test_summary_is_cached_for_at_most_one_minute
    cache = ActiveSupport::Cache::MemoryStore.new
    count = 0
    load_summary = -> { count += 1; [{ name: "東京都", count: count, active: true }] }
    start = Time.zone.local(2026, 12, 28, 12)

    Rails.stub(:cache, cache) do
      Event.stub(:prefecture_summary, load_summary) do
        travel_to(start)
        assert_equal 1, Event.cached_prefecture_summary.first[:count]
        travel_to(start + 59.seconds)
        assert_equal 1, Event.cached_prefecture_summary.first[:count]
        travel_to(start + 61.seconds)
        assert_equal 2, Event.cached_prefecture_summary.first[:count]
        assert_equal 2, count
      end
    end
  end
end
