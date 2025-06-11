class Enrollment < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :student, class_name: 'User'
  belongs_to :course
  has_many :video_progresses, dependent: :destroy
  has_many :quiz_attempts, dependent: :destroy
  
  # ===== VALIDATIONS =====
  validates :student_id, presence: true
  validates :course_id, presence: true
  validates :status, inclusion: { in: ['active', 'completed', 'dropped'] }
  
  # Prevent duplicate enrollments
  validates :student_id, uniqueness: { scope: :course_id }
  
  # Custom validation - TEMPORARILY COMMENTED OUT
  validate :student_must_be_student_role
  validate :course_must_be_published, on: :create  
  
  # ===== CALLBACKS =====
  before_validation :set_defaults
  before_create :set_enrolled_at
  after_create :log_enrollment_creation
  
  # ===== SCOPES =====
  scope :active, -> { where(status: 'active') }
  scope :completed, -> { where(status: 'completed') }
  scope :for_course, ->(course) { where(course: course) }
  scope :for_student, ->(student) { where(student: student) }
  
  # ===== INSTANCE METHODS =====
  def active?
    status == 'active'
  end
  
  def completed?
    status == 'completed'
  end
  
  def dropped?
    status == 'dropped'
  end
  
  def progress_percentage
    total_videos = course.total_videos_count
    return 0 if total_videos.zero?
    
    completed_videos = video_progresses.where(completed: true).count
    (completed_videos.to_f / total_videos * 100).round(2)
  end
  
  def videos_completed_count
    video_progresses.where(completed: true).count
  end
  
  def quizzes_attempted_count
    quiz_attempts.where(attempted: true).count
  end
  
  def mark_as_completed!
    update!(status: 'completed', completed_at: Time.current)
  end
  
  def video_completed?(video)
    video_progresses.where(video: video, completed: true).exists?
  end
  
  private
  
  def student_must_be_student_role
    if student.present? && !student.student?
      errors.add(:student, "must have student role")
    end
  end
  
  def course_must_be_published
    if course.present? && !course.published?
      errors.add(:course, "must be published to enroll")
    end
  end

  def set_defaults
    self.status = 'active' if status.blank?
  end

  def set_enrolled_at
    self.enrolled_at = Time.current if enrolled_at.blank?
  end
  
  # ADD THIS METHOD FOR DEBUGGING
  def log_enrollment_creation
    Rails.logger.info "ENROLLMENT CREATED: User #{student_id} enrolled in Course #{course_id}"
  end
end