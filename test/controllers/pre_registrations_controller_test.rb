require "test_helper"

class PreRegistrationsControllerTest < ActionDispatch::IntegrationTest
  self.fixture_table_names = []

  test "sign up page without token redirects to pre-registration" do
    get new_seller_registration_path
    assert_redirected_to new_pre_registration_path(account_type: "seller")

    get new_host_registration_path
    assert_redirected_to new_pre_registration_path(account_type: "host")
  end

  test "submitting an email creates a pre-registration and sends the sign up url" do
    assert_emails 1 do
      post pre_registrations_path, params: { pre_registration: { email: "new@example.com", account_type: "host" } }
    end

    assert_redirected_to sent_pre_registrations_path(account_type: "host")
    pr = PreRegistration.find_by!(email: "new@example.com")
    assert_equal "host", pr.account_type

    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "new@example.com" ], mail.to
    assert_includes mail.text_part.body.decoded, new_host_registration_path(token: pr.token)
  end

  test "already registered email is rejected" do
    Seller.create!(email: "taken@example.com", password: "password123")

    assert_no_emails do
      post pre_registrations_path, params: { pre_registration: { email: "taken@example.com", account_type: "seller" } }
    end
    assert_response :unprocessable_entity
    assert_select "li", text: /既に登録されています/
  end

  test "invalid or expired token redirects back to pre-registration" do
    get new_seller_registration_path(token: "bogus")
    assert_redirected_to new_pre_registration_path(account_type: "seller")
    assert_match(/無効か、有効期限が切れています/, flash[:alert])

    pr = PreRegistration.create!(email: "late@example.com", account_type: "seller")
    pr.update_columns(expires_at: 1.minute.ago)
    get new_seller_registration_path(token: pr.token)
    assert_redirected_to new_pre_registration_path(account_type: "seller")
  end

  test "valid token shows form with readonly email and completes registration" do
    pr = PreRegistration.create!(email: "ok@example.com", account_type: "seller")

    get new_seller_registration_path(token: pr.token)
    assert_response :success
    assert_select "input[name='seller[email]'][readonly][value='ok@example.com']"
    assert_select "input[name='token'][value=?]", pr.token

    # フォームから送られた email は無視され、仮登録時の email で作成される
    assert_difference("Seller.count", 1) do
      post seller_registration_path, params: {
        token: pr.token,
        seller: { email: "attacker@example.com", password: "password123", password_confirmation: "password123" }
      }
    end
    assert Seller.exists?(email: "ok@example.com")
    assert_not Seller.exists?(email: "attacker@example.com")
    assert pr.reload.used?

    # 使用済みトークンは再利用できない（未ログインの別セッションから）
    open_session do |guest|
      guest.get new_seller_registration_path(token: pr.token)
      guest.assert_redirected_to new_pre_registration_path(account_type: "seller")
    end
  end

  test "validation error keeps the token in the re-rendered form without consuming it" do
    pr = PreRegistration.create!(email: "ok@example.com", account_type: "host")

    post host_registration_path, params: { token: pr.token, host: { password: "short", password_confirmation: "short" } }
    assert_response :unprocessable_entity
    assert_select "input[name='token'][value=?]", pr.token
    assert_not pr.reload.used?
  end
end
