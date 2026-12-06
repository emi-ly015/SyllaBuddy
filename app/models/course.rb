class Course < ApplicationRecord
    has_many :enrollments, dependent: :destroy
    has_many :users, through: :enrollments

    validates :course_name, :course_code, presence: true
    validates :course_code, uniqueness: { scope: :semester }, allow_blank: true

    def self.current_semester(date = Date.current)
        if date.month <= 5
            "Spring #{date.year}"
        elsif date.month <= 8
            "Summer #{date.year}"
        else
            "Fall #{date.year}"
        end
    end
end