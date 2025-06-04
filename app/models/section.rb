# app/models/section.rb
class Section < ApplicationRecord
  # ===== ASSOCIATIONS =====
  belongs_to :course
  has_many :videos, dependent: :destroy
  has_many :quizzes, dependent: :destroy
  
  # ===== VALIDATIONS =====
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :description, presence: true
  validates :position, presence: true, numericality: { greater_than: 0 }
  validates :course_id, presence: true
  
  # Ensure position is unique within course
  validates :position, uniqueness: { scope: :course_id }
  
  # ===== SCOPES =====
  scope :ordered, -> { order(:position) }
  scope :for_course, ->(course) { where(course: course) }
  
  # ===== INSTANCE METHODS =====
  def videos_count
    videos.count
  end
  
  def quizzes_count
    quizzes.count
  end
  
  def next_section
    course.sections.where('position > ?', position).order(:position).first
  end
  
  def previous_section
    course.sections.where('position < ?', position).order(:position).last
  end
end