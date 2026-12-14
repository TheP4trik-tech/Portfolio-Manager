class CreateStockAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_analyses do |t|
      t.references :stock_snapshot, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.json :sections, null: false
      t.json :result

      t.timestamps
    end
  end
end
