class PreRegistration < ApplicationRecord
  # 仮登録から本登録できるアカウント種別と、対応する Devise モデル
  ACCOUNT_TYPES = {
    "seller" => "Seller",
    "host" => "Host"
  }.freeze

  TOKEN_LIFETIME = 24.hours

  before_validation :normalize_email
  before_validation :assign_token_and_expiry, on: :create

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :account_type, presence: true, inclusion: { in: ACCOUNT_TYPES.keys, allow_blank: true }
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true
  # 本登録済みチェックは仮登録の作成時のみ（used_at 更新時は本登録直後なので必ず存在する）
  validate :email_not_registered, on: :create

  scope :usable, -> { where(used_at: nil).where(expires_at: Time.current..) }

  # 存在し、期限内で、未使用のトークンのみ返す
  def self.find_usable(token, account_type:)
    return nil if token.blank?

    usable.find_by(token: token.to_s, account_type: account_type.to_s)
  end

  def account_class
    ACCOUNT_TYPES[account_type]&.constantize
  end

  def account_type_label
    I18n.t("pre_registrations.account_types.#{account_type}", default: account_type.to_s)
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  def used?
    used_at.present?
  end

  def usable?
    !used? && !expired?
  end

  def mark_used!
    update!(used_at: Time.current)
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def assign_token_and_expiry
    self.token ||= generate_unique_token
    self.expires_at ||= TOKEN_LIFETIME.from_now
  end

  def generate_unique_token
    loop do
      candidate = SecureRandom.urlsafe_base64(32)
      break candidate unless self.class.exists?(token: candidate)
    end
  end

  def email_not_registered
    klass = account_class
    return if klass.nil? || email.blank?

    errors.add(:email, :already_registered) if klass.exists?(email: email)
  end
end
