ENV["RAILS_ENV"] ||= "test"
require_relative "../../config/environment"
require "minitest/autorun"

class ExhibitorQueriesTest < Minitest::Test
  Account = Struct.new(:id, :last_sign_in_at, :updated_at, :created_at, keyword_init: true)

  def setup
    skip "Set PERFORMANCE_TEST_DATABASE_URL and PERFORMANCE_TEST_DATA_DIRECTORY for an isolated PostgreSQL instance" unless
      ENV["PERFORMANCE_TEST_DATABASE_URL"] && ENV["PERFORMANCE_TEST_DATA_DIRECTORY"]

    ActiveRecord::Base.establish_connection(ENV.fetch("PERFORMANCE_TEST_DATABASE_URL"))
    @connection = ActiveRecord::Base.connection
    assert_equal ENV.fetch("PERFORMANCE_TEST_DATA_DIRECTORY"), @connection.select_value("SHOW data_directory")
    @connection.begin_transaction(joinable: false)
    @connection.execute(<<~SQL)
      CREATE TEMP TABLE events (
        id bigint PRIMARY KEY, title text, start_time timestamp,
        seller_id bigint, host_id bigint, updated_at timestamp
      ) ON COMMIT DROP
    SQL
    @connection.execute(<<~SQL)
      CREATE TEMP TABLE comments (
        id bigint PRIMARY KEY, seller_id bigint, host_id bigint, updated_at timestamp
      ) ON COMMIT DROP
    SQL
    @connection.execute(<<~SQL)
      INSERT INTO events (id, title, start_time, seller_id, host_id, updated_at) VALUES
        (1, 'undated', NULL, 1, NULL, '2025-01-02'),
        (2, 'later', '2025-02-01', 1, NULL, '2025-01-03'),
        (3, 'earlier', '2025-01-01', 1, NULL, '2025-01-04'),
        (4, 'same date', '2025-01-01', 1, NULL, '2025-01-05'),
        (5, 'other seller', NULL, 2, NULL, '2025-01-06'),
        (6, 'host event', '2025-01-01', NULL, 1, '2025-01-07')
    SQL
    @connection.execute(<<~SQL)
      INSERT INTO comments (id, seller_id, host_id, updated_at) VALUES
        (1, 1, NULL, '2025-01-08'),
        (2, NULL, 1, '2025-01-09')
    SQL
    Event.reset_column_information
    Comment.reset_column_information
  end

  def teardown
    return unless @connection&.transaction_open?

    @connection.rollback_transaction
    Event.reset_column_information
    Comment.reset_column_information
  end

  def test_first_event_is_selected_per_exhibitor_in_one_query
    queries = []
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
      payload = args.last
      queries << payload[:sql] if payload[:name] != "SCHEMA" && payload[:sql].match?(/\ASELECT/i)
    end

    events = Event.first_by_exhibitor(:seller, [1, 2, 3])
    assert_equal({ 1 => "earlier", 2 => "other seller" }, events.transform_values(&:title))
    assert_equal 1, queries.size
    assert_equal({ 1 => "host event" }, Event.first_by_exhibitor(:host, [1, 2]).transform_values(&:title))
    assert_empty Event.first_by_exhibitor(:seller, [])
    assert_raises(KeyError) { Event.first_by_exhibitor(:unknown, [1]) }
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber) if subscriber
  end

  def test_account_activity_is_batched_and_uses_latest_relevant_timestamp
    accounts = [
      account(1, "2025-01-01", "2025-01-02", "2025-01-03"),
      account(2, "2025-01-10", "2025-01-02", "2025-01-03"),
      account(3, nil, "2025-01-11", "2025-01-03")
    ]
    controller = Admin::UsersController.new
    queries = []
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*args|
      payload = args.last
      queries << payload[:sql] if payload[:name] != "SCHEMA" && payload[:sql].match?(/\ASELECT/i)
    end
    results = controller.send(:account_last_active_times, accounts, :seller_id)

    assert_equal ["2025-01-08", "2025-01-10", "2025-01-11"], accounts.map { |item| results.fetch(item.id).strftime("%Y-%m-%d") }
    assert_equal 2, queries.size
    host_results = controller.send(:account_last_active_times, [accounts.first], :host_id)
    assert_equal "2025-01-09", host_results.fetch(1).strftime("%Y-%m-%d")
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber) if subscriber
  end

  def test_event_index_keeps_start_time_order_for_both_directions
    { "start_time_asc" => "ASC", "start_time_desc" => "DESC" }.each do |sort, direction|
      controller = EventsController.new
      controller.define_singleton_method(:root_path) { "/" }
      controller.define_singleton_method(:events_path) { "/events" }
      controller.params = ActionController::Parameters.new(sort: sort)
      controller.index
      actual = controller.instance_variable_get(:@events).except(:includes).pluck(:start_time)
      previous = Event.order(Arel.sql("DATE(start_time) #{direction}, start_time #{direction}")).pluck(:start_time)

      assert_equal previous, actual
    end
  end

  def test_activity_labels_and_thresholds
    helper = Object.new.extend(ApplicationHelper)
    assert_equal "記録なし", helper.admin_last_login_label(nil)
    assert_equal "login-never", helper.admin_last_login_class(nil)
    assert_equal "本日", helper.admin_last_login_label(Time.current)
    assert_equal "login-recent", helper.admin_last_login_class(89.days.ago)
    assert_equal "login-warning", helper.admin_last_login_class(90.days.ago)
    assert_equal "login-stale", helper.admin_last_login_class(180.days.ago)
  end

  private

  def account(id, sign_in, updated, created)
    Account.new(
      id: id,
      last_sign_in_at: sign_in && Time.zone.parse(sign_in),
      updated_at: Time.zone.parse(updated),
      created_at: Time.zone.parse(created)
    )
  end
end
