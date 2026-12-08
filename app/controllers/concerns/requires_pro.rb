module RequiresPro
  extend ActiveSupport::Concern

  included do
    before_action :require_pro
  end

  private

  def require_pro
    redirect_to assistant_path, alert: "Upgrade to Pro to use the Career Assistant." unless current_user.pro?
  end
end
