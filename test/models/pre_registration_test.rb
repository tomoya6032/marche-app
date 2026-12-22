require "test_helper"

class PreRegistrationTest < ActiveSupport::TestCase
  # 既存フィクスチャ（news など）はテーブルが無く読み込めないため、このテストでは使わない
  self.fixture_table_names = []

  test "generates token and 24h expiry on create" do
    pr = PreRegistration.create!(email: " New.User@Example.com ", account_type: "seller")

    assert_equal "new.user@example.com", pr.email
    assert pr.token.present?
    assert_in_delta 24.hours.from_now, pr.expires_at, 5.seconds
    assert pr.usable?
  end

  test "rejects email already registered for the same account type" do
    Seller.create!(email: "taken@example.com", password: "password123")

    pr = PreRegistration.new(email: "TAKEN@example.com", account_type: "seller")
    assert_not pr.valid?
    assert pr.errors.of_kind?(:email, :already_registered)

    assert PreRegistration.new(email: "taken@example.com", account_type: "host").valid?
  end

  test "rejects unknown account type" do
    assert_not PreRegistration.new(email: "a@example.com", account_type: "admin").valid?
  end

  test "find_usable ignores expired, used and other-type tokens" do
    pr = PreRegistration.create!(email: "a@example.com", account_type: "seller")

    assert_equal pr, PreRegistration.find_usable(pr.token, account_type: "seller")
    assert_nil PreRegistration.find_usable(pr.token, account_type: "host")
    assert_nil PreRegistration.find_usable(nil, account_type: "seller")

    pr.update_columns(expires_at: 1.minute.ago)
    assert_nil PreRegistration.find_usable(pr.token, account_type: "seller")

    pr.update_columns(expires_at: 1.hour.from_now, used_at: Time.current)
    assert_nil PreRegistration.find_usable(pr.token, account_type: "seller")
  end

  test "mark_used! works even after the account has been registered" do
    pr = PreRegistration.create!(email: "done@example.com", account_type: "seller")
    Seller.create!(email: "done@example.com", password: "password123")

    pr.mark_used!
    assert pr.reload.used?
  end
end
