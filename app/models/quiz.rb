# app/models/quiz.rb
class Quiz < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :section
  has_many :quiz_attempts, dependent: :destroy
  has_many :students_who_attempted, through: :quiz_attempts, source: :student
  has_many :questions, dependent: :destroy
  has_many :quiz_attempts, dependent: :destroy
  
  # ===== VALIDATIONS =====
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, presence: true
  validates :position, presence: true, numericality: { greater_than: 0 }, uniqueness: { scope: :section_id }
  validates :problem_statement, presence: true
  validates :sample_input, :sample_output, presence: true
  validates :position_after_video, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :section_id, presence: true
  
  # ===== SCOPES =====
  scope :ordered, -> { order(:position) }
  scope :for_section, ->(section) { where(section: section) }
  
  # ===== INSTANCE METHODS =====
  def course
    section.course
  end

  def questions_count
    questions.count
  end

  def next_quiz
    section.quizzes.where('position > ?', position).order(:position).first
  end

  def previous_quiz
    section.quizzes.where('position < ?', position).order(:position).last
  end
  
  def attempted_by?(student)
    quiz_attempts.where(student: student, attempted: true).exists?
  end
  
  def latest_attempt_by(student)
    quiz_attempts.where(student: student).order(:created_at).last
  end
  
  def attempts_count
    quiz_attempts.where(attempted: true).count
  end
  
  def success_rate
    return 0 if attempts_count.zero?
    
    # You'll need to define success criteria based on your business logic
    # For now, assuming any submitted attempt is a success
    successful_attempts = quiz_attempts.where(attempted: true, execution_error: nil).count
    (successful_attempts.to_f / attempts_count * 100).round(2)
  end
end