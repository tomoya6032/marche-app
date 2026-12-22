class PreRegistrationMailer < ApplicationMailer
  # 仮登録したメールアドレス宛に本登録用URLを送る
  def sign_up_instructions(pre_registration)
    @pre_registration = pre_registration
    @sign_up_url = sign_up_url_for(pre_registration)
    @expires_at = pre_registration.expires_at

    mail(
      to: pre_registration.email,
      subject: "【つながるマルシェ】#{pre_registration.account_type_label}本登録のご案内"
    )
  end

  private

  def sign_up_url_for(pre_registration)
    case pre_registration.account_type
    when "seller" then new_seller_registration_url(token: pre_registration.token)
    when "host" then new_host_registration_url(token: pre_registration.token)
    else raise ArgumentError, "unknown account_type: #{pre_registration.account_type}"
    end
  end
end
