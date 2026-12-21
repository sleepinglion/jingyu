# Devise 와 has_secure_password 는 같은 bcrypt 해시를 쓰므로 이름만 바꾸면 기존 비밀번호가 그대로 통한다
class ReplaceDeviseWithRailsAuthentication < ActiveRecord::Migration[8.1]
  def change
    rename_column :users, :encrypted_password, :password_digest

    remove_index :users, :reset_password_token, unique: true
    remove_column :users, :reset_password_token, :string, limit: 150
    remove_column :users, :reset_password_sent_at, :datetime, precision: nil
    remove_column :users, :remember_created_at, :datetime, precision: nil

    create_table :sessions do |t|
      t.references :user, null: false
      t.string :ip_address
      t.string :user_agent
      t.timestamps
    end
  end
end
