# frozen_string_literal: true

# OVERRIDE Hyku v7.1.0 to let a tenant's Tag Manager snippet through the Content-Security-Policy.
module GoogleTagManagerHelperDecorator
  def render_gtm_head(host)
    html = super
    return html if html.blank?

    HykuKnapsack::ContentSecurityPolicy.allow_scripts(request, html)
    HykuKnapsack::ContentSecurityPolicy.allow_google(request)
    html
  end
end

GoogleTagManagerHelper.prepend(GoogleTagManagerHelperDecorator)
