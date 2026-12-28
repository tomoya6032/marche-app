class Admin::UsersController < Admin::BaseController
  # 全イベント一覧のソート定義（ホワイトリスト）。
  # value は Arel.sql で固定文字列のみを渡し、params を直接 order に渡さない。
  # likes_count は EventLike の counter_cache カラム。
  EVENT_SORT_OPTIONS = {
    "created_desc"  => { label: "登録が新しい順", order: Arel.sql("events.created_at DESC, events.id DESC") },
    "start_asc"     => { label: "開催日が近い順", order: Arel.sql("events.start_time ASC NULLS LAST, events.created_at DESC, events.id DESC") },
    "start_desc"    => { label: "開催日が遠い順", order: Arel.sql("events.start_time DESC NULLS LAST, events.created_at DESC, events.id DESC") },
    "featured_first" => { label: "注目ピックアップ順", order: Arel.sql("events.is_featured DESC, events.start_time ASC NULLS LAST, events.created_at DESC, events.id DESC") },
    "likes_desc"    => { label: "いいね数が多い順", order: Arel.sql("events.likes_count DESC, events.start_time ASC NULLS LAST, events.created_at DESC, events.id DESC") },
    "likes_asc"     => { label: "いいね数が少ない順", order: Arel.sql("events.likes_count ASC, events.start_time ASC NULLS LAST, events.created_at DESC, events.id DESC") }
  }.freeze
  DEFAULT_EVENT_SORT = "created_desc".freeze

  helper_method :event_sort_options

  def index
    @sellers = Seller.order(created_at: :desc).page(params[:seller_page]).per(10)
    @hosts = Host.order(created_at: :desc).page(params[:host_page]).per(10)
    @total_sellers = Seller.count
    @total_hosts = Host.count
    @recent_sellers = @sellers
    @recent_hosts = @hosts
    @seller_last_active_times = account_last_active_times(@sellers, :seller_id)
    @host_last_active_times = account_last_active_times(@hosts, :host_id)
    @total_events = Event.count
    # 全イベントの総閲覧数（event_views テーブルの全件数。ページネーション前の全体集計）
    @total_views_count = EventView.count
    @total_views_this_week = EventView.recent_week.count
    # @recent_events = Event.includes(:seller, :host).order(created_at: :desc).limit(5) # セラーとホストを含めて取得
    @recent_notices = Notice.order(published_at: :desc).limit(10)
    @notices = Notice.order(published_at: :desc).limit(10) # 最新5件のお知らせを取得
    @faqs = Faq.all
    @users = User.all.page(params[:page]).per(10) # usersのページネーションも確認
    @recent_events = Event.where(is_featured: true).order(created_at: :desc).page(params[:recent_events_page]).per(5) # 例えば5件表示
    # 他のデータ取得処理...
    # ★★★ ここを修正：全てのイベントをページネーション付きで取得する ★★★
    # 変数名を @all_events のように変更し、kaminariを適用
    # パフォーマンス向上: 必要なカラムのみ選択し、関連 (seller, host) を eager-load する
    @event_sort = EVENT_SORT_OPTIONS.key?(params[:event_sort]) ? params[:event_sort] : DEFAULT_EVENT_SORT
    @all_events = Event.select(:id, :title, :start_time, :venue, :likes_count, :seller_id, :host_id, :is_featured, :created_at)
               .includes(:seller, :host)
               .order(EVENT_SORT_OPTIONS.fetch(@event_sort)[:order])
               .page(params[:event_page]).per(10) # 例えば10件表示


    # 注目イベントのチェックボックス更新用のダミーオブジェクト
    # フォームヘルパーを使うために必要です。実態はデータベースには保存しません。
    # このオブジェクト自体はページネーションには影響しません。
    @event_for_form = Event.new

    # @recent_events の定義が2回あったので、もし「注目イベント一覧」として別表示が必要なら、
    # 別の変数名（例: @featured_events）にして、適切な場所でページネーションを適用してください。
    # 例： @featured_events = Event.where(is_featured: true).order(created_at: :desc).page(params[:featured_events_page]).per(5)
  end

  def show
    @user = User.find(params[:id])
    @admin_comments = @user.comments.order(created_at: :desc)
  rescue ActiveRecord::RecordNotFound
    redirect_to admin_users_path, alert: "該当するユーザーが見つかりませんでした。"
  end

  def edit
    @user = User.find(params[:id])
    @admin_comments = @user.comments.order(created_at: :desc)
  rescue ActiveRecord::RecordNotFound
    redirect_to admin_users_path, alert: "該当するユーザーが見つかりませんでした。"
  end

  def update
    @user = User.find(params[:id])
    if @user.update(user_params)
      redirect_to admin_users_path, notice: "ユーザー情報を更新しました。"
    else
      @admin_comments = @user.comments.order(created_at: :desc)
      flash.now[:alert] = "ユーザー情報の更新に失敗しました。"
      render :edit
    end
  rescue ActiveRecord::RecordNotFound
    redirect_to admin_users_path, alert: "該当するユーザーが見つかりませんでした。"
  end

  def edit_seller
    @seller = Seller.find_by(id: params[:id])
    @admin_comments = @seller.comments.order(created_at: :desc) if @seller&.respond_to?(:comments)
    if @seller.nil?
      redirect_to admin_sellers_path, alert: "該当するセラーが見つかりませんでした。"
    end
    render "admin/sellers/edit" # セラー編集用のビューを指定
  end

  def update_seller
    @seller = Seller.find_by(id: params[:id])
    if @seller.nil?
      redirect_to admin_sellers_path, alert: "該当するセラーが見つかりませんでした。"
    elsif @seller.update(admin_comment: params[:admin_comment])
      redirect_to admin_sellers_path, notice: "セラーのコメントを更新しました。"
    else
      flash.now[:alert] = "セラーのコメントの更新に失敗しました。"
      render "admin/sellers/edit"
    end
  end

  def edit_host
    @host = Host.find_by(id: params[:id])
    @admin_comments = @host.comments.order(created_at: :desc) if @host&.respond_to?(:comments)
    if @host.nil?
      redirect_to admin_hosts_path, alert: "該当するホストが見つかりませんでした。"
    end
    render "admin/hosts/edit" # ホスト編集用のビューを指定
  end

  def update_host
    @host = Host.find_by(id: params[:id])
    if @host.nil?
      redirect_to admin_hosts_path, alert: "該当するホストが見つかりませんでした。"
    elsif @host.update(admin_comment: params[:admin_comment])
      redirect_to admin_hosts_path, notice: "ホストのコメントを更新しました。"
    else
      flash.now[:alert] = "ホストのコメントの更新に失敗しました。"
      render "admin/hosts/edit"
    end
  end


  private

  def account_last_active_times(accounts, column)
    ids = accounts.map(&:id)
    event_updates = Event.where(column => ids).group(column).maximum(:updated_at)
    comment_updates = Comment.where(column => ids).group(column).maximum(:updated_at)

    accounts.to_h do |account|
      [account.id, [account.last_sign_in_at, event_updates[account.id], comment_updates[account.id], account.updated_at, account.created_at].compact.max]
    end
  end

  # セレクトボックス用 [[label, value], ...]
  def event_sort_options
    EVENT_SORT_OPTIONS.map { |value, opt| [ opt[:label], value ] }
  end

  def user_params
    params.require(:user).permit(:name, :email, :address, :phone_number, :website)
  end

  def find_user
    Seller.find_by(id: params[:id]) || Host.find_by(id: params[:id])
  end
end
