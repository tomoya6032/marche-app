class PreRegistrationsController < ApplicationController
  before_action :set_account_type

  # GET /pre_registrations/new?account_type=seller|host
  def new
    @pre_registration = PreRegistration.new(account_type: @account_type)
  end

  # POST /pre_registrations
  def create
    @pre_registration = PreRegistration.new(pre_registration_params.merge(account_type: @account_type))

    unless @pre_registration.save
      render :new, status: :unprocessable_entity
      return
    end

    # 本登録 URL をユーザーに届けられなかった場合はレコードを残さず、やり直してもらう
    begin
      PreRegistrationMailer.sign_up_instructions(@pre_registration).deliver_now
    rescue StandardError => e
      Rails.logger.error("[PreRegistration] mail delivery failed: #{e.class}: #{e.message}")
      @pre_registration.destroy
      flash.now[:alert] = "メールの送信に失敗しました。時間をおいて再度お試しください。"
      render :new, status: :unprocessable_entity
      return
    end

    redirect_to sent_pre_registrations_path(account_type: @account_type)
  end

  # GET /pre_registrations/sent
  def sent; end

  private

  def set_account_type
    requested = params[:account_type].presence || params.dig(:pre_registration, :account_type).presence
    @account_type = PreRegistration::ACCOUNT_TYPES.key?(requested) ? requested : "seller"
  end

  def pre_registration_params
    params.fetch(:pre_registration, {}).permit(:email)
  end
end
