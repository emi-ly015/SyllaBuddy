class Course < ApplicationRecord
    SEASONS = { 1..5 => "Spring", 6..8 => "Summer", 9..12 => "Fall" }.freeze

    has_many :enrollments, dependent: :destroy
    has_many :users, through: :enrollments

    validates :course_name, :course_code, presence: true
    validates :course_code, uniqueness: { scope: :semester }, allow_blank: true

    def self.current_semester(date = Date.current)
        season = SEASONS.find { |months, _| months.cover?(date.month) }.last
        "#{season} #{date.year}"
    end
end