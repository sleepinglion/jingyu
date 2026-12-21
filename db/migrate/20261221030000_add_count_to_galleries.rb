class AddCountToGalleries < ActiveRecord::Migration[8.1]
  def change
    add_column :galleries, :count, :integer, default: 0, null: false
  end
end
