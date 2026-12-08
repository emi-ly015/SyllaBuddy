class ColdEmailsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def new
    @cold_email_request = ColdEmailRequest.new
  end

  def create
    @cold_email_request = ColdEmailRequest.new(cold_email_params)

    if current_user.can_send_ai_message? && @cold_email_request.valid?
      @draft = CareerAssistant.draft_cold_email(current_user, @cold_email_request)
      render :new
    else
      render :new, status: :unprocessable_content
    end
  rescue CareerAssistant::Error
    flash.now[:alert] = "The assistant could not respond. Please try again."
    render :new, status: :service_unavailable
  end

  private

  def cold_email_params
    params.expect(cold_email_request: %i[name role purpose])
  end
end
