class CreatePreRegistrations < ActiveRecord::Migration[8.0]
  def change
    create_table :pre_registrations do |t|
      t.string :email, null: false
      # 本登録先のアカウント種別（seller / host）
      t.string :account_type, null: false
      t.string :token, null: false
      t.datetime :expires_at, null: false
      t.datetime :used_at

      t.timestamps
    end

    add_index :pre_registrations, :token, unique: true
    add_index :pre_registrations, [ :email, :account_type ]
  end
end
