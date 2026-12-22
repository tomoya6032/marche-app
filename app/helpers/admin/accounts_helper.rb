module Admin::AccountsHelper
  # 管理画面でセラー／ホスト名を公開プロフィールページへのリンクとして表示する。
  # - Seller → seller_path(seller)           (/sellers/:id)
  # - Host   → public_host_profile_path(host) (/:slug または /:id)
  # 公開ページを持たない／nil の場合はプレーンテキスト（または fallback）を返す。
  def public_profile_link(account, fallback: "未設定", **options)
    return fallback if account.nil?

    path = public_profile_path_for(account)
    name = account.respond_to?(:display_name) ? account.display_name : account.to_s
    return name if path.blank?

    css = [ "public-profile-link", options.delete(:class) ].compact.join(" ")
    link_to(path, { target: "_blank", rel: "noopener noreferrer", class: css, title: "公開ページを新しいタブで開く" }.merge(options)) do
      safe_join([ name, content_tag(:i, "", class: "fas fa-external-link-alt public-profile-icon", "aria-hidden": true) ], " ")
    end
  end

  def public_profile_path_for(account)
    case account
    when Seller then seller_path(account)
    when Host then public_host_profile_path(account)
    end
  rescue ActionController::UrlGenerationError
    nil
  end
end
