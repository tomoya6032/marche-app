require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :amazon
  config.active_storage.resolve_model_to_route = :rails_storage_proxy
  config.active_storage.variant_processor = :mini_magick

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Serve Active Storage blobs and variants through Rails so browsers never follow
  # cross-origin redirects to S3 when resolving image tags.
  config.action_dispatch.default_headers.merge!({
    "Cross-Origin-Resource-Policy" => "cross-origin"
  })

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # Replace the default in-process memory cache store with a durable alternative.
  config.cache_store = :solid_cache_store
  # Solid Cache がメインのデータベース接続を使うように設定
  config.solid_cache.connects_to = { database: { writing: :primary } } # または { database: { writing: :production } }

  # Replace the default in-process and non-durable queuing backend for Active Job.
  config.active_job.queue_adapter = :solid_queue
  # config.solid_queue.connects_to = { database: { writing: :queue } }
  


  # WARNING: 画像の自動分析を無効にします。
  # これにより、Active Storage が画像サイズなどのメタデータを保存しなくなります。
  # この設定は、Active Storage の分析ジョブのエラーを回避するための一時的な手段です。
  # 必要に応じて、後でこの設定を元に戻し、Solid Queue の問題を調査してください。
  config.active_storage.analyze = false

  # Active Job アダプターの変更
  config.active_job.queue_adapter = :async

  # Solid Queue 関連の設定は、一旦全てコメントアウトするか削除します。
  # config.solid_queue.connects_to = { database: { writing: :queue } } # この行をコメントアウトまたは削除
  # config.cache_store = :solid_cache_store # Solid Cacheも使わない場合
  # config.solid_cache.connects_to = { database: { writing: :primary } } # Solid Cacheも使わない場合

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Set host to be used by links generated in mailer templates.
  # APP_HOST が未設定の場合、action_controller 側には host を設定しない。
  # 設定すると *_url ヘルパーがリクエストのホストより優先して使うため、
  # ダミー値（example.com）が SNS シェア URL や canonical に混入してしまう。
  app_host = ENV["APP_HOST"].presence
  config.action_mailer.default_url_options = { host: app_host || "marche-lab.com", protocol: "https" }
  config.action_controller.default_url_options = { host: app_host, protocol: "https" } if app_host

  # Gmail SMTP でメール送信（GMAIL_ADDRESS / GMAIL_APP_PASSWORD は Heroku の環境変数で設定）
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.perform_deliveries = true
  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.smtp_settings = {
    address: "smtp.gmail.com",
    port: 587,
    domain: "gmail.com",
    user_name: ENV["GMAIL_ADDRESS"],
    password: ENV["GMAIL_APP_PASSWORD"],
    authentication: "plain",
    enable_starttls_auto: true
  }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  config.assets.compile = false

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
