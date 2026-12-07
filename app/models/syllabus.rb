class Syllabus < ApplicationRecord
  belongs_to :user
  belongs_to :course
  has_one_attached :file

  scope :this_month, -> { where(created_at: Time.current.all_month) }

  validate :file_must_be_a_readable_pdf

  private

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
