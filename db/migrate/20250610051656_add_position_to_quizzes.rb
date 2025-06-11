class AddPositionToQuizzes < ActiveRecord::Migration[8.0]
  def change
    add_column :quizzes, :position, :integer
    add_index :quizzes, [:section_id, :position], unique: true
    
    # Set default positions for existing quizzes
    reversible do |dir|
      dir.up do
        Quiz.reset_column_information
        Quiz.includes(:section).group_by(&:section_id).each do |section_id, quizzes|
          quizzes.each_with_index do |quiz, index|
            quiz.update_column(:position, index + 1)
          end
        end
      end
    end
  end
end