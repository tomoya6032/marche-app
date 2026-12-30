ENV["RAILS_ENV"] ||= "test"
require_relative "../../../config/environment"
require "minitest/autorun"
require "nokogiri"

class PickupSliderTest < Minitest::Test
  Images = Struct.new(:image) do
    def attached? = !image.nil?
    def any? = attached?
    def first = image
  end
  EventCard = Struct.new(:id, :title, :description, :start_time, :images)

  View = Class.new(ActionView::Base.with_empty_template_cache) do
    def render(*args, **kwargs, &block)
      return "".html_safe if ["header/header", "footer/footer"].include?(args.first)
      super
    end

    def events_path(*) = "/events"
    def facilities_path(*) = "/facilities"
    def recruitment_path(*) = "/recruitment"
    def event_path(event) = "/events/#{event.id}"
    def rails_storage_proxy_path(image) = "/images/#{image}"
    def paginate(*) = "".html_safe
    def asset_path(name, **) = "/assets/#{name}"
  end

  def test_empty_sections_show_messages_without_sliders
    page = render_page(0, 0)
    assert_includes page.text, "注目イベントは現在ありません。"
    assert_includes page.text, "近日開催のイベントはありません。"
    assert_empty page.css(".pickup-slider")
  end

  def test_one_or_two_events_are_not_duplicated_or_animated_in_either_section
    [1, 2].each do |count|
      page = render_page(count, count)
      [".pickup-top", ".upcoming-slider"].each do |section|
        assert_equal count, page.css("#{section} .pickup-slider .event-item").size
        assert_empty page.css("#{section} .pickup-slider--animated, #{section} .pickup-slider__group[aria-hidden]")
      end
    end
  end

  def test_both_sliders_render_accessible_duplicates_and_use_different_speeds
    [3, 5].each do |count|
      page = render_page(count, count)
      { ".pickup-top" => 12, ".upcoming-slider" => 16 }.each do |section, seconds|
        slider = page.at_css("#{section} .pickup-slider--animated")
        refute_nil slider
        assert_includes slider["style"], "--pickup-count: #{count};"
        assert_includes slider["style"], "--pickup-duration: #{count * seconds}s;"
        groups = slider.css(".pickup-slider__group")
        assert_equal [count, count], groups.map { |group| group.css(".event-item").size }
        assert_equal "true", groups.last["aria-hidden"]
        assert groups.last.css("a").all? { |link| link["tabindex"] == "-1" }
        assert_equal groups.first.css("a").map { |link| link["href"] },
                     groups.last.css("a").map { |link| link["href"] }
        assert_equal "/images/sample", groups.first.at_css("img")["src"]
        assert_includes groups.first.text, "2026/01/02"
      end
      assert page.at_css(".pickup-top .pickup-slider__group .event-item:nth-child(2) a .event-no-image")
      assert page.at_css(".upcoming-slider .pickup-slider__group .event-item:nth-child(2) .event-no-image")
      assert_nil page.at_css(".upcoming-slider .pickup-slider__group .event-item:nth-child(2) a .event-no-image")
    end
  end

  def test_sliders_handle_different_event_counts_independently
    page = render_page(0, 3)
    assert_empty page.css(".pickup-top .pickup-slider")
    assert_equal 1, page.css(".upcoming-slider .pickup-slider--animated").size
  end

  private

  def render_page(featured_count, upcoming_count)
    events = [featured_count, upcoming_count].map do |count|
      count.times.map do |index|
        EventCard.new(index + 1, "Event #{index + 1}", "Description", Date.new(2026, 1, 2), Images.new(index.zero? ? "sample" : nil))
      end
    end
    view = View.with_view_paths([Rails.root.join("app/views")])
    view.assign(featured_events: events.first, notices: [], popular_events: [], recent_events: events.last, prefecture_summary: [])
    Nokogiri::HTML.fragment(view.render(template: "home/index"))
  end
end
