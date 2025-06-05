# app/models/course.rb
class Course < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :instructor, class_name: 'User'
  has_many :sections, dependent: :destroy
  has_many :enrollments, dependent: :destroy
  has_many :students, through: :enrollments, source: :student

  has_one_attached :course_image
  
  # Through sections
  has_many :videos, through: :sections
  has_many :quizzes, through: :sections
  
  # ===== VALIDATIONS =====
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, presence: true, length: { minimum: 10 }
  validates :status, inclusion: { in: ['draft', 'published', 'archived'] }
  validates :instructor_id, presence: true
  
  # Custom validation
  validate :instructor_must_be_instructor_role
  
  # ===== SCOPES =====
  scope :published, -> { where(status: 'published') }
  scope :draft, -> { where(status: 'draft') }
  scope :by_instructor, ->(instructor) { where(instructor: instructor) }
  
  # ===== INSTANCE METHODS =====
  def published?
    status == 'published'
  end
  
  def draft?
    status == 'draft'
  end
  
  def archived?
    status == 'archived'
  end
  
  def total_videos_count
    videos.count
  end
  
  def total_quizzes_count
    quizzes.count
  end
  
  def enrollment_count
    enrollments.count
  end
  
  private
  
  def instructor_must_be_instructor_role
    if instructor.present? && !instructor.instructor?
      errors.add(:instructor, "must have instructor role")
    end
  end
end