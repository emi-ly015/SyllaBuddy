class Course < ApplicationRecord
    SEASONS = { 1..5 => "Spring", 6..8 => "Summer", 9..12 => "Fall" }.freeze
    scope :in_semester, ->(semester) { where(semester: semester) }
    scope :with_subject, ->(subject) { subject.present? ? where(subject: subject) : all }

    has_many :enrollments, dependent: :destroy
    has_many :users, through: :enrollments

    validates :course_name, :course_code, presence: true
    validates :course_code, uniqueness: { scope: :semester }, allow_blank: true

    def self.current_semester(date = Date.current)
      season = SEASONS.find { |months, _| months.cover?(date.month) }.last
      "#{season} #{date.year}"
    end

    def self.enroll(user, attrs)
      course = find_or_initialize_by(course_code: attrs[:course_code], semester: current_semester)
      course.assign_attributes(attrs.slice(:course_name, :subject)) if course.new_record?

      enrollment = Enrollment.new(user: user, course: course, timings: attrs[:timings])
      return enrollment unless course.save
      
      begin
        enrollment.save
      rescue ActiveRecord::RecordNotUnique
        enrollment.errors.add(:course_id, "You have already added this course.")
      end
        enrollment
    end

    def current?
      semester == self.class.current_semester
    end

    def peers_for(user)
      users.where.not(id: user.id)
    end
end
