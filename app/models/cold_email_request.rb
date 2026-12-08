class ColdEmailRequest
  include ActiveModel::Model

  attr_accessor :name, :role, :purpose

  validates :purpose, presence: true
end
