class CreateQuizzes < ActiveRecord::Migration[8.0]
  def change
    create_table :quizzes do |t|
      t.string :title
      t.text :description
      t.integer :position_after_video
      t.text :problem_statement
      t.text :sample_input
      t.text :sample_output
      t.references :section, null: false, foreign_key: true

      t.timestamps
    end
  end
end
