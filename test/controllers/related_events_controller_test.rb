require "test_helper"

class RelatedEventsControllerTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  test "prioritizes the same seller and fills remaining slots by resolved prefecture" do
    seller = Seller.create!(email: "related-seller@example.com", password: "password")
    current = create_event("current", seller: seller, prefecture: "テスト県")
    same_later = create_event("same later", seller: seller, start_time: 5.days.from_now)
    same_earlier = create_event("same earlier", seller: seller, start_time: 3.days.from_now)
    area_earlier = create_event("area earlier", prefecture: "テスト県", start_time: 1.day.from_now)
    area_address = create_event("area address", venue: "会場", address: " テスト県市内", start_time: 2.days.from_now)
    area_later = create_event("area later", prefecture: "テスト県", start_time: 4.days.from_now)
    create_event("too many", prefecture: "テスト県", start_time: 6.days.from_now)
    create_event("past", seller: seller, start_time: 1.day.ago)
    create_event("different prefecture", prefecture: "大阪府", address: "テスト県市内", start_time: 1.hour.from_now)
    create_event("different venue", venue: "東京都", address: "テスト県市内", start_time: 1.hour.from_now)

    related = related_events_for(current)
    assert_equal [same_earlier, same_later, area_earlier, area_address, area_later], related
    assert related.all? { |event| event.association(:seller).loaded? && event.association(:host).loaded? && event.association(:images_attachments).loaded? }
  end

  test "limits same-exhibitor results to the five nearest events" do
    seller = Seller.create!(email: "related-limit@example.com", password: "password")
    current = create_event("current", seller: seller)
    events = 6.times.map { |index| create_event("same #{index}", seller: seller, start_time: (index + 1).days.from_now) }

    assert_equal events.first(5), related_events_for(current)
  end

  test "prioritizes the same host and does not fill without a prefecture" do
    host = Host.create!(email: "related-host@example.com", password: "password")
    current = create_event("current", host: host)
    related = create_event("same host", host: host)
    create_event("other", prefecture: "東京都")

    assert_equal [related], related_events_for(current)
  end

  test "returns no events when no matching upcoming event exists" do
    current = create_event("current")
    create_event("past", start_time: 1.day.ago)

    assert_empty related_events_for(current)
  end

  private

  def create_event(title, **attributes)
    Event.create!({ title: title, description: "説明", start_time: 1.day.from_now }.merge(attributes))
  end

  def related_events_for(event)
    controller = EventsController.new
    controller.instance_variable_set(:@event, event)
    controller.send(:build_related_events)
  end
end
