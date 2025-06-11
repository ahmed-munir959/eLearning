class AddFieldsToQuestions < ActiveRecord::Migration[8.0]
  def change
    add_column :questions, :points, :decimal, precision: 5, scale: 2, default: 1.0
    add_column :questions, :correct_answer, :text
    add_column :questions, :explanation, :text
    
    # Add indexes for better performance
    add_index :questions, [:quiz_id, :position], unique: true
    add_index :questions, :question_type
  end
end