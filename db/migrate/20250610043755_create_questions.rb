class CreateQuestions < ActiveRecord::Migration[8.0]
  def change
    create_table :questions do |t|
      t.references :quiz, null: false, foreign_key: true
      t.text :content, null: false
      t.string :question_type, null: false, default: 'multiple_choice'
      t.integer :position, null: false
      t.decimal :points, precision: 5, scale: 2, default: 1.0
      t.text :correct_answer
      t.text :explanation
      
      t.timestamps
    end
    
    add_index :questions, [:quiz_id, :position], unique: true
    add_index :questions, :question_type
  end
end