require "test_helper"

class EventTest < ActiveSupport::TestCase
  # 既存フィクスチャ（news など）はテーブルが無く読み込めないため、このテストでは使わない
  self.fixture_table_names = []

  test "display_prefecture prefers prefecture column" do
    event = Event.new(prefecture: "大阪府", venue: "東京都", address: "北海道札幌市")
    assert_equal "大阪府", event.display_prefecture
  end

  test "display_prefecture falls back to venue when it is a prefecture name" do
    assert_equal "東京都", Event.new(venue: "東京都").display_prefecture
    assert_nil Event.new(venue: "〇〇公園").display_prefecture
  end

  test "display_prefecture falls back to the prefecture found in address" do
    assert_equal "神奈川県", Event.new(venue: "〇〇公園", address: " 神奈川県横浜市中区1-1").display_prefecture
    assert_nil Event.new(address: "住所不明").display_prefecture
    assert_nil Event.new.display_prefecture
  end
end
