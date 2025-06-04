class CreateVideoProgresses < ActiveRecord::Migration[8.0]
  def change
    create_table :video_progresses do |t|
      t.references :student, null: false, foreign_key: { to_table: :users }
      t.references :video, null: false, foreign_key: true
      t.references :enrollment, null: false, foreign_key: true
      t.boolean :completed
      t.datetime :completed_at

      t.timestamps
    end
  end
end
