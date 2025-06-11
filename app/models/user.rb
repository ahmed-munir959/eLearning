# app/models/user.rb
class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable

  # ===== ASSOCIATIONS =====
  # As instructor
  has_many :courses, foreign_key: 'instructor_id', dependent: :destroy
  
  # As student
  has_many :enrollments, foreign_key: 'student_id', dependent: :destroy
  has_many :enrolled_courses, through: :enrollments, source: :course
  has_many :video_progresses, foreign_key: 'student_id', dependent: :destroy
  has_many :quiz_attempts, foreign_key: 'student_id', dependent: :destroy
  
  # ===== VALIDATIONS =====
  validates :phone_number, presence: true, uniqueness: true
  validates :login, presence: true, uniqueness: true
  validates :first_name, :last_name, :country, :role, presence: true
  validates :role, inclusion: { in: ['student', 'instructor'] }
  
  # ===== SCOPES =====
  scope :instructor, -> { where(role: 'instructor') }
  scope :student, -> { where(role: 'student') }
  
  # ===== CALLBACKS =====
  before_validation :set_login
  
  # ===== CLASS METHODS =====
  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    
    if login = conditions.delete(:login)
      where(conditions.to_h).where(
        ["lower(email) = :value OR phone_number = :value", 
         { value: login.downcase }]
      ).first
    elsif email = conditions.delete(:email)
      where(conditions.to_h).where(
        ["lower(email) = :value", { value: email.downcase }]
      ).first
    elsif phone = conditions.delete(:phone_number)
      where(conditions.to_h).where(phone_number: phone).first
    else
      where(conditions.to_h).first
    end
  end
  
  # ===== INSTANCE METHODS =====
  def student?
    role == 'student'
  end
  
  def instructor?
    role == 'instructor'
  end
  
  def full_name
    "#{first_name} #{last_name}".strip
  end
  
  def enrolled_in?(course)
    # Use direct database query instead of association to avoid caching issues
    Enrollment.where(course: course, student: self).exists?
  end
  
  def can_access_course?(course)
    (instructor? && course.instructor == self) || enrolled_in?(course)
  end
  
  private
  
  def set_login
    if email.present? && (login.blank? || login != email)
      self.login = email
    end
  end
end