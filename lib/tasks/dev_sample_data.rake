# 開発環境用のサンプルデータ投入タスク
#
#   bin/rails dev:sample_data
#
# - development 環境以外では実行しない
# - 既存データは一切削除・更新しない（メールアドレス／タイトルで find_or_create）
# - 何度実行しても重複しない
namespace :dev do
  desc "開発環境にサンプルデータ（管理者・セラー・ホスト・イベント・閲覧ログなど）を投入する"
  task sample_data: :environment do
    abort "このタスクは development 環境でのみ実行できます（現在: #{Rails.env}）" unless Rails.env.development?

    db_name = ActiveRecord::Base.connection.current_database
    puts "接続先DB: #{db_name}"
    puts "投入前: events=#{Event.count} sellers=#{Seller.count} hosts=#{Host.count} administrators=#{Administrator.count}"
    puts

    password = ENV.fetch("SAMPLE_PASSWORD", "password123")
    image_dir = Rails.root.join("app/assets/images")

    attach_image = lambda do |attachment, filename|
      path = image_dir.join(filename)
      next unless path.exist?
      next if attachment.attached?

      attachment.attach(io: File.open(path), filename: filename, content_type: Marcel::MimeType.for(path))
    end

    # ---------------------------------------------------------------
    # 管理者 / サイト設定
    # ---------------------------------------------------------------
    admin = Administrator.find_or_create_by!(email: "admin@example.com") do |a|
      a.password = password
      a.password_confirmation = password
    end
    puts "管理者: #{admin.email}"

    SiteSetting.instance
    puts "サイト設定: OK"

    # ---------------------------------------------------------------
    # セラー（個人出店）
    # ---------------------------------------------------------------
    sellers_data = [
      { email: "seller1@example.com", name: "ハンドメイド雑貨 こもれび", description: "布小物やアクセサリーを一つひとつ手作りしています。マルシェでの出店を中心に活動中。", address: "東京都世田谷区", website: "https://example.com/komorebi", image: "handmade.png",
        business_hours_days: "土日祝", past_exhibitions_names: "下北沢マルシェ,二子玉川朝市", past_exhibitions_dates: "2026-04,2026-06" },
      { email: "seller2@example.com", name: "農園やさい畑", description: "朝採れの無農薬野菜と自家製ジャムを販売しています。", address: "千葉県柏市", website: "https://example.com/yasaibatake", image: "vegetables.png",
        business_hours_days: "週末", past_exhibitions_names: "柏の葉マルシェ", past_exhibitions_dates: "2026-05" },
      { email: "seller3@example.com", name: "キッチンカー そらいろ", description: "スパイスカレーと自家焙煎コーヒーのキッチンカーです。", address: "神奈川県横浜市", website: "https://example.com/sorairo", image: "kitchen car.png",
        business_hours_days: "金土日", past_exhibitions_names: "みなとみらいフードフェス", past_exhibitions_dates: "2026-03" }
    ]

    sellers = sellers_data.map do |data|
      image = data.delete(:image)
      seller = Seller.find_or_create_by!(email: data[:email]) do |s|
        s.assign_attributes(data.merge(password: password, password_confirmation: password))
      end
      attach_image.call(seller.image, image)
      puts "セラー: #{seller.email} (#{seller.name})"
      seller
    end

    # ---------------------------------------------------------------
    # ホスト（ショップ出店 / 主催者）
    # ---------------------------------------------------------------
    hosts_data = [
      { email: "host1@example.com", name: "みまもりラボ", slug: "mimamori-lab", description: "地域をつなぐマルシェを企画・運営しています。", address: "東京都渋谷区", website: "https://example.com/mimamori", top_image: "marche.png",
        news: "春のマルシェ出店者募集を開始しました。", topics: "毎月第2土曜日に定期開催中。", goods_introduction: "オリジナルトートバッグやステッカーを販売しています。" },
      { email: "host2@example.com", name: "海辺のマルシェ実行委員会", slug: "umibe-marche", description: "湘南エリアでビーチマルシェを開催しています。", address: "神奈川県藤沢市", website: "https://example.com/umibe", top_image: "beach.jpg",
        news: "夏季限定ナイトマルシェを開催します。", topics: "海を眺めながら楽しめるマルシェ。", goods_introduction: "地元の海産物加工品を中心にご紹介。" },
      { email: "host3@example.com", name: "山のてしごと市", slug: "yama-teshigoto", description: "長野の工房が集まるクラフトマーケットです。", address: "長野県松本市", website: "https://example.com/yama", top_image: "workshop.png",
        news: "秋の収穫祭と同時開催が決定しました。", topics: "木工・陶芸・染織のワークショップあり。", goods_introduction: "松本の職人による木工品。" }
    ]

    hosts = hosts_data.map do |data|
      top_image = data.delete(:top_image)
      host = Host.find_or_create_by!(email: data[:email]) do |h|
        h.assign_attributes(data.merge(password: password, password_confirmation: password))
      end
      attach_image.call(host.top_image, top_image)
      puts "ホスト: #{host.email} (#{host.name}, slug=#{host.slug})"
      host
    end

    # ---------------------------------------------------------------
    # イベント
    # ---------------------------------------------------------------
    now = Time.zone.now
    events_data = [
      { title: "下北沢ハンドメイドマルシェ", venue: "東京都", address: "東京都世田谷区北沢2-1-1 下北沢駅前広場", start: now + 5.days, hours: 6, owner: sellers[0], price: "入場無料", is_free: true, featured: true, image: "handmade.png",
        description: "布小物・アクセサリー・陶器など、50店舗以上のハンドメイド作家が集まるマルシェです。ワークショップも開催！" },
      { title: "柏の葉 朝市マルシェ", venue: "千葉県", address: "千葉県柏市若柴178 柏の葉キャンパス駅前", start: now + 2.days, hours: 4, owner: sellers[1], price: "入場無料", is_free: true, featured: true, image: "vegetables.png",
        description: "地元農家の朝採れ野菜、焼きたてパン、自家製ジャムが並ぶ朝市です。早起きしてお越しください。" },
      { title: "みなとみらい キッチンカーフェス", venue: "神奈川県", address: "神奈川県横浜市西区みなとみらい2-2-1 臨港パーク", start: now + 9.days, hours: 8, owner: sellers[2], price: "入場無料（飲食は有料）", is_free: true, featured: false, image: "kitchen car.png",
        description: "全国から集まった人気キッチンカー30台が大集合。スパイスカレーからスイーツまで食べ歩きを楽しめます。" },
      { title: "渋谷つながるマルシェ Vol.12", venue: "東京都", address: "東京都渋谷区神南1-19-8 渋谷公園通り", start: now + 12.days, hours: 7, owner: hosts[0], price: "入場無料", is_free: true, featured: true, image: "marche.png",
        description: "毎月第2土曜日に開催している定例マルシェ。今回は春の新生活応援をテーマに雑貨・グリーン・フードが集まります。" },
      { title: "湘南ビーチマルシェ", venue: "神奈川県", address: "神奈川県藤沢市片瀬海岸2-20 片瀬西浜", start: now + 20.days, hours: 6, owner: hosts[1], price: "入場無料", is_free: true, featured: false, image: "beach.jpg",
        description: "海を眺めながら楽しむビーチマルシェ。地元の海産物加工品、サーフ雑貨、ライブ演奏もあります。" },
      { title: "松本クラフトマーケット 2026 春", venue: "長野県", address: "長野県松本市丸の内4-1 松本城公園", start: now + 30.days, hours: 7, owner: hosts[2], price: "入場無料", is_free: true, featured: false, image: "workshop.png",
        description: "木工・陶芸・染織など長野の工房が集まるクラフトマーケット。職人によるワークショップも同時開催。" },
      { title: "大阪 中之島 週末マルシェ", venue: "大阪府", address: "大阪府大阪市北区中之島1-1-27 中之島公園", start: now + 15.days, hours: 6, owner: hosts[0], price: "入場無料", is_free: true, featured: false, image: "vegetables2.png",
        description: "関西の生産者と作家が集まる週末マルシェ。川沿いの芝生でピクニック気分を楽しめます。" },
      { title: "札幌 大通ファーマーズマーケット", venue: "北海道", address: "北海道札幌市中央区大通西3丁目 大通公園", start: now + 25.days, hours: 5, owner: sellers[1], price: "入場無料", is_free: true, featured: false, image: "vegetables.png",
        description: "北海道の新鮮な農産物と乳製品が集まるファーマーズマーケット。試食コーナーも充実。" },
      { title: "福岡 天神ナイトマルシェ", venue: "福岡県", address: "福岡県福岡市中央区天神1-1 警固公園", start: now + 18.days, hours: 4, owner: hosts[1], price: "入場無料", is_free: true, featured: false, image: "slider1.png",
        description: "仕事帰りに立ち寄れる夜のマルシェ。ランタンの灯りの下でフードとクラフトを楽しめます。" },
      { title: "オンライン ハンドメイド講座「刺繍ブローチをつくろう」", venue: "東京都", address: "オンライン開催", start: now + 7.days, hours: 2, owner: sellers[0], price: "2,500円（材料キット込み）", is_free: false, featured: false, image: "handmade.png",
        is_online: true, online_url: "https://example.com/online-workshop",
        description: "ご自宅から参加できるオンラインワークショップ。材料キットを事前にお届けします。初心者歓迎。" },
      { title: "二子玉川 春の朝市（終了）", venue: "東京都", address: "東京都世田谷区玉川1-14 二子玉川公園", start: now - 10.days, hours: 4, owner: sellers[0], price: "入場無料", is_free: true, featured: false, image: "slider2.png",
        description: "桜並木の下で開催した春の朝市。多くの方にご来場いただきありがとうございました。" },
      { title: "江の島 サンセットマルシェ（終了）", venue: "神奈川県", address: "神奈川県藤沢市江の島2-3 江の島サムエル・コッキング苑前", start: now - 25.days, hours: 5, owner: hosts[1], price: "入場無料", is_free: true, featured: false, image: "slider3.png",
        description: "夕日を眺めながらのサンセットマルシェ。次回開催をお楽しみに。" }
    ]

    events = events_data.map do |data|
      owner = data[:owner]
      event = Event.find_or_create_by!(title: data[:title]) do |e|
        e.description = data[:description]
        e.venue = data[:venue]
        e.prefecture = data[:venue]
        e.address = data[:address]
        e.start_time = data[:start]
        e.end_time = data[:start] + data[:hours].hours
        e.price = data[:price]
        e.is_free = data[:is_free]
        e.is_online = data.fetch(:is_online, false)
        e.online_url = data[:online_url]
        e.is_featured = data[:featured]
        e.organizer = owner.name
        e.contact_info = owner.email
        e.website = owner.website
        e.capacity = "制限なし"
        e.status = 1
        e.seller = owner if owner.is_a?(Seller)
        e.host = owner if owner.is_a?(Host)
      end
      attach_image.call(event.images, data[:image]) unless event.images.attached?
      puts "イベント: #{event.title} (#{event.venue} / #{event.start_time.strftime('%m/%d')})"
      event
    end

    # ---------------------------------------------------------------
    # 閲覧ログ（人気ランキング用）/ いいね
    # ---------------------------------------------------------------
    if EventView.where(viewed_at: 1.week.ago..now).none?
      view_weights = { 0 => 42, 1 => 35, 3 => 28, 2 => 15, 4 => 9, 6 => 6, 8 => 4, 9 => 3 }
      view_weights.each do |index, count|
        event = events[index]
        count.times do |i|
          EventView.create!(event: event, ip_address: "192.0.2.#{(i % 200) + 1}", viewed_at: now - rand(0..6).days - rand(0..23).hours)
        end
      end
      puts "閲覧ログ: #{view_weights.values.sum}件"
    else
      puts "閲覧ログ: 既存データがあるためスキップ"
    end

    if EventLike.none?
      [[0, sellers[1]], [0, sellers[2]], [0, hosts[1]], [1, sellers[0]], [3, sellers[0]], [3, sellers[2]], [4, sellers[0]]].each do |index, actor|
        attrs = actor.is_a?(Seller) ? { seller: actor } : { host: actor }
        EventLike.find_or_create_by!({ event: events[index] }.merge(attrs))
      end
      puts "いいね: #{EventLike.count}件"
    else
      puts "いいね: 既存データがあるためスキップ"
    end

    # ---------------------------------------------------------------
    # FAQ / お知らせ
    # ---------------------------------------------------------------
    [
      ["出店するにはどうすればいいですか？", 1],
      ["利用料金はかかりますか？", 2],
      ["イベント情報はどのように掲載されますか？", 3],
      ["退会したい場合はどうすればいいですか？", 4]
    ].each do |question, order|
      Faq.find_or_create_by!(question: question) { |f| f.note_url = "https://note.com/example/n/faq#{order}"; f.order = order }
    end
    puts "FAQ: #{Faq.count}件"

    [
      ["つながるマルシェ β版を公開しました", "地域のマルシェ情報をまとめて探せるサービスを公開しました。", now - 30.days],
      ["都道府県別イベント検索を追加しました", "トップページから47都道府県ごとにイベントを探せるようになりました。", now - 10.days],
      ["新規会員登録がメール認証方式に変わりました", "セキュリティ強化のため、メールアドレス確認後に本登録いただく方式に変更しました。", now - 1.day]
    ].each do |title, content, published_at|
      Notice.find_or_create_by!(title: title) { |n| n.content = content; n.published_at = published_at }
    end
    puts "お知らせ: #{Notice.count}件"

    puts
    puts "投入後: events=#{Event.count} sellers=#{Seller.count} hosts=#{Host.count} administrators=#{Administrator.count}"
    puts
    puts "ログイン情報（パスワードは共通: #{password}）"
    puts "  管理者: admin@example.com  → /administrator/sign_in"
    puts "  セラー: seller1@example.com, seller2@example.com, seller3@example.com → /sellers/sign_in"
    puts "  ホスト: host1@example.com, host2@example.com, host3@example.com → /auth/sign_in"
  end
end
