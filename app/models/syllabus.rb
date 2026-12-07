class Syllabus < ApplicationRecord
  belongs_to :user
  belongs_to :course
  has_one_attached :file
  has_many :events, -> { order(:event_time) }, dependent: :destroy
  has_many :chat_messages, -> { order(:created_at, :id) }, dependent: :destroy

  scope :this_month, -> { where(created_at: Time.current.all_month) }
  scope :completed, -> { where(status: "completed") }

  validate :file_must_be_a_readable_pdf
  validate :within_monthly_upload_limit, on: :create

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def retry_extraction
    return false unless failed?

    update!(status: "processing", error_message: nil)
    ExtractSyllabusEventsJob.perform_later(self)
    true
  end

  private

  def within_monthly_upload_limit
    return if user.nil? || user.can_upload_syllabus?

    errors.add(:base, "You have reached your monthly upload limit")
  end

  def file_must_be_a_readable_pdf
    if !file.attached? || file.content_type != "application/pdf"
      errors.add(:base, "Syllabus must be a PDF file")
    elsif file.byte_size.zero?
      errors.add(:base, "The PDF file is empty")
    elsif file.byte_size > 10.megabytes
      errors.add(:base, "Syllabus must be 10 MB or smaller")
    elsif !pdf_header?
      errors.add(:base, "The PDF file could not be read")
    end
  end

  def pdf_header?
    change = attachment_changes["file"]
    return true if change.nil?

    io = change.attachable.is_a?(Hash) ? change.attachable[:io] : change.attachable
    io.rewind
    header = io.read(5)
    io.rewind
    header == "%PDF-"
  end
end
