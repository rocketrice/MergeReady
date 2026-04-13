class CreateQueries < ActiveRecord::Migration[8.1]
  def change
    create_table :queries do |t|
      t.string :language, null: false
      t.string :experience, null: false
      t.string :time_commitment, null: false
      t.jsonb :result_issue_urls, null: false, default: []
      t.integer :result_count, null: false, default: 0
      t.integer :duration_ms, null: false, default: 0
      t.timestamps
    end

    add_index :queries, :created_at
  end
end
