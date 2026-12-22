# Devise の RegistrationsController に include して、
# 仮登録（PreRegistration）で発行された有効なトークンがないと
# 本登録フォームの表示・送信ができないようにする。
module PreRegistrationGated
  extend ActiveSupport::Concern

  included do
    before_action :require_usable_pre_registration, only: [ :new, :create ]
    helper_method :pre_registration
  end

  # GET /sign_up?token=xxx
  def new
    super do |resource|
      resource.email = pre_registration.email
    end
  end

  # POST /sign_up
  def create
    super do |resource|
      pre_registration.mark_used! if resource.persisted?
    end
  end

  protected

  attr_reader :pre_registration

  # メールアドレスは仮登録時のものに固定し、フォームからの改ざんを無効化する
  def sign_up_params
    super.merge(email: pre_registration.email)
  end

  def pre_registration_account_type
    resource_name.to_s
  end

  def pre_registration_token
    params[:token].presence
  end

  def require_usable_pre_registration
    @pre_registration = PreRegistration.find_usable(pre_registration_token, account_type: pre_registration_account_type)
    return if @pre_registration

    flash[:alert] =
      if pre_registration_token.present?
        "登録用URLが無効か、有効期限が切れています。お手数ですが、再度メールアドレスの登録からやり直してください。"
      else
        "新規登録にはメールアドレスの確認が必要です。まずはメールアドレスをご登録ください。"
      end
    redirect_to new_pre_registration_path(account_type: pre_registration_account_type)
  end
end
