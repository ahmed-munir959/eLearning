class Question < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :quiz
  has_many :answer_choices, dependent: :destroy
  has_many :quiz_answers, dependent: :destroy
  
  # ===== VALIDATIONS =====
  validates :content, presence: true, length: { minimum: 5 }
  validates :question_type, inclusion: { in: ['multiple_choice', 'true_false', 'short_answer'] }
  validates :position, presence: true, numericality: { greater_than: 0 }
  validates :quiz_id, presence: true
  
  # Ensure position is unique within quiz
  validates :position, uniqueness: { scope: :quiz_id }
  
  # ===== SCOPES =====
  scope :ordered, -> { order(:position) }
  scope :for_quiz, ->(quiz) { where(quiz: quiz) }
  
  # ===== INSTANCE METHODS =====
  def multiple_choice?
    question_type == 'multiple_choice'
  end
  
  def true_false?
    question_type == 'true_false'
  end
  
  def short_answer?
    question_type == 'short_answer'
  end
end