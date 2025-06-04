class CreateEnrollments < ActiveRecord::Migration[8.0]
  def change
    create_table :enrollments do |t|
      t.references :student, null: false, foreign_key: { to_table: :users }
      t.references :course, null: false, foreign_key: true
      t.datetime :enrolled_at
      t.datetime :completed_at
      t.string :status

      t.timestamps
    end
  end
end
