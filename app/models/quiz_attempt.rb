# app/models/quiz_attempt.rb
class QuizAttempt < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :student, class_name: 'User'
  belongs_to :quiz
  belongs_to :enrollment
  
  # ===== VALIDATIONS =====
  validates :student_id, presence: true
  validates :quiz_id, presence: true
  validates :enrollment_id, presence: true
  validates :submitted_code, presence: true, if: :attempted?
  
  # Custom validations
  validate :student_must_be_enrolled_in_course
  validate :quiz_must_belong_to_enrolled_course
  
  # ===== CALLBACKS =====
  before_save :set_attempted_at
  
  # ===== SCOPES =====
  scope :attempted, -> { where(attempted: true) }
  scope :successful, -> { where(attempted: true, execution_error: nil) }
  scope :for_student, ->(student) { where(student: student) }
  scope :for_quiz, ->(quiz) { where(quiz: quiz) }
  scope :for_enrollment, ->(enrollment) { where(enrollment: enrollment) }
  scope :latest_first, -> { order(created_at: :desc) }
  scope :ordered, -> { order(:created_at) } 
  
  # ===== INSTANCE METHODS =====
  def successful?
    attempted? && execution_error.blank?
  end
  
  def failed?
    attempted? && execution_error.present?
  end
  
  def course
    enrollment.course
  end
  
  def submit_code!(code)
    update!(
      submitted_code: code,
      attempted: true,
      attempted_at: Time.current
    )
  end
  
  def set_execution_result!(output: nil, error: nil)
    update!(
      execution_output: output,
      execution_error: error
    )
  end
  
  private
  
  def student_must_be_enrolled_in_course
    if enrollment.present? && student.present? && enrollment.student != student
      errors.add(:base, "Student must match enrollment")
    end
  end
  
  def quiz_must_belong_to_enrolled_course
    if quiz.present? && enrollment.present? && quiz.course != enrollment.course
      errors.add(:base, "Quiz must belong to enrolled course")
    end
  end
  
  def set_attempted_at
    if attempted_changed? && attempted?
      self.attempted_at = Time.current
    end
  end
end