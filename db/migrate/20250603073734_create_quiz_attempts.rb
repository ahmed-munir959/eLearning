class CreateQuizAttempts < ActiveRecord::Migration[8.0]
  def change
    create_table :quiz_attempts do |t|
      t.references :student, null: false, foreign_key: { to_table: :users }
      t.references :quiz, null: false, foreign_key: true
      t.references :enrollment, null: false, foreign_key: true
      t.text :submitted_code
      t.text :execution_output
      t.text :execution_error
      t.boolean :attempted
      t.datetime :attempted_at

      t.timestamps
    end
  end
end
