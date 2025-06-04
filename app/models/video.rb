# app/models/video.rb
class Video < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :section
  has_many :video_progresses, dependent: :destroy
  has_many :students_who_watched, through: :video_progresses, source: :student
  
  # ===== VALIDATIONS =====
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, presence: true
  validates :video_file_path, presence: true
  validates :position, presence: true, numericality: { greater_than: 0 }
  validates :section_id, presence: true
  
  # Ensure position is unique within section
  validates :position, uniqueness: { scope: :section_id }
  
  # ===== SCOPES =====
  scope :ordered, -> { order(:position) }
  scope :for_section, ->(section) { where(section: section) }
  
  # ===== INSTANCE METHODS =====
  def course
    section.course
  end
  
  def watched_by?(student)
    video_progresses.where(student: student, completed: true).exists?
  end
  
  def progress_for(student)
    video_progresses.find_by(student: student)
  end
  
  def completion_rate
    return 0 if course.enrollment_count.zero?
    
    completed_count = video_progresses.where(completed: true).count
    (completed_count.to_f / course.enrollment_count * 100).round(2)
  end
  
  def next_video
    section.videos.where('position > ?', position).order(:position).first
  end
  
  def previous_video
    section.videos.where('position < ?', position).order(:position).last
  end
end