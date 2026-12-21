# impressionist 대신 count 컬럼만 쓴다
# 예전 DB 에 impressions 테이블이 있으면 쌓인 기록(글마다 서로 다른 IP 수)을 count 에 더한다
# impressions 테이블은 원본 기록이라 여기서 지우지 않는다. 필요 없으면 직접 drop 하면 된다
class ReplaceImpressionistWithCount < ActiveRecord::Migration[8.1]
  TABLES = { "Blog" => :blogs, "Gallery" => :galleries, "Notice" => :notices,
             "Question" => :questions, "GuestBook" => :guest_books, "Faq" => :faqs }.freeze

  def up
    add_column :galleries, :count, :integer, default: 0, null: false
    add_impressions "+"
  end

  def down
    add_impressions "-"
    remove_column :galleries, :count
  end

  private

  def add_impressions(operator)
    return unless table_exists?(:impressions)

    count = quote_column_name(:count)
    TABLES.each do |type, table|
      execute <<~SQL
        UPDATE #{table} SET #{count} = #{count} #{operator} (
          SELECT COUNT(DISTINCT ip_address) FROM impressions
          WHERE impressionable_type = '#{type}' AND impressionable_id = #{table}.id)
      SQL
    end
  end
end
