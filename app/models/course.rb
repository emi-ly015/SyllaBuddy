class Course < ApplicationRecord
  has_many :enrollments
  has_many :users, through: :enrollments

  def peers_for(user)
    users.where.not(id: user.id)
  end
end
