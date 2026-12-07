class ColdEmailsController < ApplicationController
  before_action :authenticate_user!
  include RequiresPro

  def new
    @cold_email_request = ColdEmailRequest.new
  end

  def create
    @cold_email_request = ColdEmailRequest.new(params.expect(cold_email_request: %i[name role purpose]))

    if !current_user.can_send_ai_message?
      render :new, status: :unprocessable_content
    elsif @cold_email_request.invalid?
      render :new, status: :unprocessable_content
    else
      @draft = CareerAssistant.draft_cold_email(current_user, @cold_email_request)
      render :new
    end
  rescue CareerAssistant::Error
    flash.now[:alert] = "The assistant could not respond. Please try again."
    render :new, status: :service_unavailable
  end
end
