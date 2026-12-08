class ProjectRecommendationRequest
  include ActiveModel::Model

  attr_accessor :resume, :skills

  validate :resume_or_skills_present
  validate :resume_is_a_pdf

  private

  def resume_or_skills_present
    errors.add(:base, "Please upload a resume or enter your skills") if resume.blank? && skills.blank?
  end

  def resume_is_a_pdf
    errors.add(:base, "Resume must be a PDF file") if resume.present? && resume.content_type != "application/pdf"
  end
end
