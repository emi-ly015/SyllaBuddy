class ChatMessage < ApplicationRecord
  belongs_to :user
  belongs_to :syllabus

  validates :sender, inclusion: { in: %w[student chatbot] }
end
